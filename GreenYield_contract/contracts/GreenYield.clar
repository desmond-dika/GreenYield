;; title: GreenYield
;; version: 1.0.0
;; summary: Carbon Credit Lending and Borrowing Protocol
;; description: A DeFi protocol for generating synthetic yield through carbon credit lending and borrowing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-insufficient-collateral (err u103))
(define-constant err-loan-exists (err u104))
(define-constant err-no-loan (err u105))
(define-constant err-loan-healthy (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-pool-depleted (err u109))

;; Collateralization ratio (150% = 150)
(define-constant collateral-ratio u150)
(define-constant liquidation-threshold u120)
(define-constant base-interest-rate u5) ;; 5% annual

;; Data Variables
(define-data-var total-carbon-credits uint u0)
(define-data-var total-supplied uint u0)
(define-data-var total-borrowed uint u0)
(define-data-var protocol-reserves uint u0)

;; Data Maps

;; Carbon credit balances
(define-map carbon-balances principal uint)

;; Lending pool deposits
(define-map lender-deposits
    principal
    {
        amount: uint,
        timestamp: uint
    }
)

;; Active loans
(define-map active-loans
    principal
    {
        borrowed-amount: uint,
        collateral-amount: uint,
        interest-rate: uint,
        start-block: uint,
        last-interaction: uint
    }
)

;; Credit ratings (affects interest rates)
(define-map credit-scores principal uint)

;; Read-only functions

(define-read-only (get-carbon-balance (account principal))
    (default-to u0 (map-get? carbon-balances account))
)

(define-read-only (get-lender-deposit (account principal))
    (map-get? lender-deposits account)
)

(define-read-only (get-active-loan (account principal))
    (map-get? active-loans account)
)

(define-read-only (get-credit-score (account principal))
    (default-to u50 (map-get? credit-scores account))
)

(define-read-only (get-total-supplied)
    (var-get total-supplied)
)

(define-read-only (get-total-borrowed)
    (var-get total-borrowed)
)

(define-read-only (get-protocol-reserves)
    (var-get protocol-reserves)
)

(define-read-only (calculate-interest (borrowed-amount uint) (blocks-elapsed uint) (interest-rate uint))
    ;; Simple interest calculation: (amount * rate * blocks) / (100 * blocks-per-year)
    ;; Assuming ~52,560 blocks per year (10 min block time)
    (/ (* (* borrowed-amount interest-rate) blocks-elapsed) u5256000)
)

(define-read-only (get-loan-health (borrower principal))
    (match (map-get? active-loans borrower)
        loan
        (let
            (
                (collateral (get collateral-amount loan))
                (borrowed (get borrowed-amount loan))
                (interest (calculate-interest
                    borrowed
                    (- stacks-block-height (get last-interaction loan))
                    (get interest-rate loan)))
                (total-debt (+ borrowed interest))
            )
            ;; Health ratio = (collateral * 100) / total-debt
            (ok (/ (* collateral u100) total-debt))
        )
        err-no-loan
    )
)

(define-read-only (calculate-max-borrow (collateral-amount uint))
    ;; Max borrow = (collateral * 100) / collateral-ratio
    (/ (* collateral-amount u100) collateral-ratio)
)

;; Public functions

;; Mint carbon credits (only owner - simulates credit verification/issuance)
(define-public (mint-carbon-credits (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (let
            (
                (current-balance (get-carbon-balance recipient))
            )
            (map-set carbon-balances recipient (+ current-balance amount))
            (var-set total-carbon-credits (+ (var-get total-carbon-credits) amount))
            (ok true)
        )
    )
)

;; Transfer carbon credits
(define-public (transfer-credits (recipient principal) (amount uint))
    (let
        (
            (sender-balance (get-carbon-balance tx-sender))
        )
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        (map-set carbon-balances tx-sender (- sender-balance amount))
        (map-set carbon-balances recipient (+ (get-carbon-balance recipient) amount))
        (ok true)
    )
)

;; Supply carbon credits to lending pool
(define-public (supply-to-pool (amount uint))
    (let
        (
            (sender-balance (get-carbon-balance tx-sender))
            (existing-deposit (default-to
                {amount: u0, timestamp: u0}
                (map-get? lender-deposits tx-sender)))
        )
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer credits from user to contract
        (map-set carbon-balances tx-sender (- sender-balance amount))

        ;; Update lender deposit
        (map-set lender-deposits tx-sender
            {
                amount: (+ (get amount existing-deposit) amount),
                timestamp: stacks-block-height
            }
        )

        (var-set total-supplied (+ (var-get total-supplied) amount))
        (ok true)
    )
)

;; Withdraw from lending pool
(define-public (withdraw-from-pool (amount uint))
    (let
        (
            (deposit (unwrap! (map-get? lender-deposits tx-sender) err-not-found))
            (deposited-amount (get amount deposit))
            (available-liquidity (- (var-get total-supplied) (var-get total-borrowed)))
        )
        (asserts! (>= deposited-amount amount) err-insufficient-balance)
        (asserts! (>= available-liquidity amount) err-pool-depleted)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Calculate and add interest earned
        (let
            (
                (blocks-elapsed (- stacks-block-height (get timestamp deposit)))
                (interest-earned (calculate-interest deposited-amount blocks-elapsed base-interest-rate))
            )
            ;; Update deposit
            (if (is-eq amount deposited-amount)
                (map-delete lender-deposits tx-sender)
                (map-set lender-deposits tx-sender
                    {
                        amount: (- deposited-amount amount),
                        timestamp: stacks-block-height
                    }
                )
            )

            ;; Transfer credits back to user (including interest)
            (map-set carbon-balances tx-sender
                (+ (get-carbon-balance tx-sender) amount interest-earned))

            (var-set total-supplied (- (var-get total-supplied) amount))
            (ok true)
        )
    )
)

;; Borrow carbon credits with STX collateral
(define-public (borrow-credits (borrow-amount uint) (collateral-amount uint))
    (let
        (
            (max-borrow (calculate-max-borrow collateral-amount))
            (available-liquidity (- (var-get total-supplied) (var-get total-borrowed)))
            (existing-loan (map-get? active-loans tx-sender))
        )
        (asserts! (is-none existing-loan) err-loan-exists)
        (asserts! (<= borrow-amount max-borrow) err-insufficient-collateral)
        (asserts! (<= borrow-amount available-liquidity) err-pool-depleted)
        (asserts! (> borrow-amount u0) err-invalid-amount)
        (asserts! (> collateral-amount u0) err-invalid-amount)

        ;; Transfer STX as collateral (simulated by recording)
        ;; In production, would use stx-transfer?

        ;; Create loan record
        (map-set active-loans tx-sender
            {
                borrowed-amount: borrow-amount,
                collateral-amount: collateral-amount,
                interest-rate: base-interest-rate,
                start-block: stacks-block-height,
                last-interaction: stacks-block-height
            }
        )

        ;; Transfer borrowed credits to borrower
        (map-set carbon-balances tx-sender
            (+ (get-carbon-balance tx-sender) borrow-amount))

        (var-set total-borrowed (+ (var-get total-borrowed) borrow-amount))
        (ok true)
    )
)

;; Repay loan
(define-public (repay-loan (repay-amount uint))
    (let
        (
            (loan (unwrap! (map-get? active-loans tx-sender) err-no-loan))
            (borrowed (get borrowed-amount loan))
            (collateral (get collateral-amount loan))
            (interest (calculate-interest
                borrowed
                (- stacks-block-height (get last-interaction loan))
                (get interest-rate loan)))
            (total-debt (+ borrowed interest))
            (user-balance (get-carbon-balance tx-sender))
        )
        (asserts! (>= user-balance repay-amount) err-insufficient-balance)
        (asserts! (> repay-amount u0) err-invalid-amount)

        ;; Deduct repayment from user balance
        (map-set carbon-balances tx-sender (- user-balance repay-amount))

        ;; Add to protocol reserves (interest portion)
        (let
            (
                (interest-portion (if (>= repay-amount total-debt)
                    interest
                    (/ (* repay-amount interest) total-debt)))
            )
            (var-set protocol-reserves (+ (var-get protocol-reserves) interest-portion))

            ;; Update or close loan
            (if (>= repay-amount total-debt)
                (begin
                    ;; Loan fully repaid - return collateral
                    (map-delete active-loans tx-sender)
                    (var-set total-borrowed (- (var-get total-borrowed) borrowed))
                    ;; In production, would return STX collateral here
                    (ok true)
                )
                (begin
                    ;; Partial repayment
                    (map-set active-loans tx-sender
                        (merge loan {
                            borrowed-amount: (- total-debt repay-amount),
                            last-interaction: stacks-block-height
                        })
                    )
                    (ok true)
                )
            )
        )
    )
)

;; Liquidate undercollateralized loan
(define-public (liquidate-loan (borrower principal))
    (let
        (
            (loan (unwrap! (map-get? active-loans borrower) err-no-loan))
            (health-ratio (unwrap! (get-loan-health borrower) err-no-loan))
        )
        (asserts! (< health-ratio liquidation-threshold) err-loan-healthy)

        ;; Close the loan
        (map-delete active-loans borrower)
        (var-set total-borrowed (- (var-get total-borrowed) (get borrowed-amount loan)))

        ;; Liquidator receives collateral (minus penalty)
        ;; In production, would transfer STX collateral to liquidator

        ;; Improve credit score for liquidator
        (map-set credit-scores tx-sender
            (+ (get-credit-score tx-sender) u5))

        ;; Worsen credit score for liquidated borrower
        (map-set credit-scores borrower
            (if (> (get-credit-score borrower) u10)
                (- (get-credit-score borrower) u10)
                u0))

        (ok true)
    )
)

;; Update credit score (only owner - simulates credit assessment)
(define-public (update-credit-score (account principal) (score uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set credit-scores account score)
        (ok true)
    )
)

;; Initialize contract
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok true)
    )
)