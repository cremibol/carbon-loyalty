;; title: carbon-loyalty
;; version: 1.0.0
;; summary: A smart contract rewarding long-term carbon credit holders with bonus credits and exclusive access
;; description: This contract manages carbon credits, tracks holding periods, and rewards loyal holders
;; with bonus credits and tier-based exclusive access privileges.

;; traits
;;

;; token definitions
;; Define the fungible token for carbon credits
(define-fungible-token carbon-credit)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-transfer-failed (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-not-eligible (err u106))

;; Holding period thresholds in blocks (approximately)
;; Assuming ~10 min per block on Stacks
(define-constant tier-bronze-blocks u4320)   ;; ~30 days
(define-constant tier-silver-blocks u8640)   ;; ~60 days
(define-constant tier-gold-blocks u17280)    ;; ~120 days

;; Bonus percentages (basis points: 100 = 1%)
(define-constant bonus-bronze u500)   ;; 5%
(define-constant bonus-silver u1000)  ;; 10%
(define-constant bonus-gold u2000)    ;; 20%

;; data vars
;;
(define-data-var total-carbon-credits-minted uint u0)
(define-data-var bonus-pool uint u0)
(define-data-var rewards-enabled bool true)

;; data maps
;;
;; Track user carbon credit holdings
(define-map user-holdings
    principal
    {
        balance: uint,
        first-acquired-at: uint,
        last-claimed-at: uint,
        total-bonuses-earned: uint
    }
)

;; Track exclusive access tiers
(define-map user-tier
    principal
    (string-ascii 10)
)

;; Track which users have exclusive access features enabled
(define-map exclusive-access
    principal
    bool
)

;; public functions
;;

;; Mint new carbon credits (owner only)
(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-mint? carbon-credit amount recipient))
        (var-set total-carbon-credits-minted (+ (var-get total-carbon-credits-minted) amount))

        ;; Initialize or update user holdings
        (match (map-get? user-holdings recipient)
            existing-holding
                (map-set user-holdings recipient
                    (merge existing-holding { balance: (+ (get balance existing-holding) amount) })
                )
            ;; First time acquiring credits
            (map-set user-holdings recipient {
                balance: amount,
                first-acquired-at: stacks-block-height,
                last-claimed-at: u0,
                total-bonuses-earned: u0
            })
        )
        (ok amount)
    )
)

;; Transfer carbon credits
(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer the tokens
        (try! (ft-transfer? carbon-credit amount sender recipient))

        ;; Update sender holdings
        (let
            (
                (sender-holding (unwrap! (map-get? user-holdings sender) err-insufficient-balance))
            )
            (map-set user-holdings sender
                (merge sender-holding {
                    balance: (- (get balance sender-holding) amount)
                })
            )
        )

        ;; Update recipient holdings
        (match (map-get? user-holdings recipient)
            recipient-holding
                (map-set user-holdings recipient
                    (merge recipient-holding {
                        balance: (+ (get balance recipient-holding) amount)
                    })
                )
            ;; First time receiving credits
            (map-set user-holdings recipient {
                balance: amount,
                first-acquired-at: stacks-block-height,
                last-claimed-at: u0,
                total-bonuses-earned: u0
            })
        )

        (ok amount)
    )
)

;; Claim loyalty bonus based on holding period
(define-public (claim-loyalty-bonus)
    (let
        (
            (user tx-sender)
            (holding-info (unwrap! (map-get? user-holdings user) err-not-eligible))
            (holding-period (- stacks-block-height (get first-acquired-at holding-info)))
            (current-balance (get balance holding-info))
            (bonus-amount (calculate-bonus current-balance holding-period))
        )
        (asserts! (var-get rewards-enabled) err-not-eligible)
        (asserts! (> current-balance u0) err-insufficient-balance)
        (asserts! (>= holding-period tier-bronze-blocks) err-not-eligible)

        ;; Check if user has claimed recently (prevent spam, require at least 30 days between claims)
        (asserts!
            (or
                (is-eq (get last-claimed-at holding-info) u0)
                (>= (- stacks-block-height (get last-claimed-at holding-info)) tier-bronze-blocks)
            )
            err-already-claimed
        )

        ;; Mint bonus credits
        (try! (ft-mint? carbon-credit bonus-amount user))

        ;; Update user holdings
        (map-set user-holdings user
            (merge holding-info {
                balance: (+ current-balance bonus-amount),
                last-claimed-at: stacks-block-height,
                total-bonuses-earned: (+ (get total-bonuses-earned holding-info) bonus-amount)
            })
        )

        ;; Update tier based on holding period
        (update-user-tier user holding-period)

        (ok bonus-amount)
    )
)

;; Grant exclusive access (owner or self if eligible)
(define-public (grant-exclusive-access (user principal))
    (let
        (
            (tier (get-user-tier user))
        )
        (asserts!
            (or
                (is-eq tx-sender contract-owner)
                (and (is-eq tx-sender user) (not (is-eq tier "none")))
            )
            err-not-authorized
        )
        (map-set exclusive-access user true)
        (ok true)
    )
)

;; Revoke exclusive access (owner only)
(define-public (revoke-exclusive-access (user principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set exclusive-access user false)
        (ok true)
    )
)

;; Add to bonus pool (owner only)
(define-public (fund-bonus-pool (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set bonus-pool (+ (var-get bonus-pool) amount))
        (ok (var-get bonus-pool))
    )
)

;; Toggle rewards system (owner only)
(define-public (toggle-rewards (enabled bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set rewards-enabled enabled)
        (ok enabled)
    )
)

;; read only functions
;;

;; Get carbon credit balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance carbon-credit account))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply carbon-credit))
)

;; Get user holdings info
(define-read-only (get-user-holdings (user principal))
    (ok (map-get? user-holdings user))
)

;; Get user tier
(define-read-only (get-user-tier (user principal))
    (default-to "none" (map-get? user-tier user))
)

;; Check if user has exclusive access
(define-read-only (has-exclusive-access (user principal))
    (default-to false (map-get? exclusive-access user))
)

;; Calculate potential bonus for a user
(define-read-only (get-potential-bonus (user principal))
    (match (map-get? user-holdings user)
        holding-info
            (let
                (
                    (holding-period (- stacks-block-height (get first-acquired-at holding-info)))
                    (current-balance (get balance holding-info))
                )
                (ok (calculate-bonus current-balance holding-period))
            )
        (ok u0)
    )
)

;; Get holding period in blocks
(define-read-only (get-holding-period (user principal))
    (match (map-get? user-holdings user)
        holding-info
            (ok (- stacks-block-height (get first-acquired-at holding-info)))
        (ok u0)
    )
)

;; Check if user is eligible for bonus claim
(define-read-only (is-eligible-for-bonus (user principal))
    (match (map-get? user-holdings user)
        holding-info
            (let
                (
                    (holding-period (- stacks-block-height (get first-acquired-at holding-info)))
                    (last-claimed (get last-claimed-at holding-info))
                )
                (ok (and
                    (var-get rewards-enabled)
                    (>= holding-period tier-bronze-blocks)
                    (or
                        (is-eq last-claimed u0)
                        (>= (- stacks-block-height last-claimed) tier-bronze-blocks)
                    )
                ))
            )
        (ok false)
    )
)

;; Get contract stats
(define-read-only (get-contract-stats)
    (ok {
        total-minted: (var-get total-carbon-credits-minted),
        total-supply: (ft-get-supply carbon-credit),
        bonus-pool: (var-get bonus-pool),
        rewards-enabled: (var-get rewards-enabled)
    })
)

;; private functions
;;

;; Calculate bonus based on balance and holding period
(define-private (calculate-bonus (balance uint) (holding-period uint))
    (let
        (
            (bonus-rate
                (if (>= holding-period tier-gold-blocks)
                    bonus-gold
                    (if (>= holding-period tier-silver-blocks)
                        bonus-silver
                        (if (>= holding-period tier-bronze-blocks)
                            bonus-bronze
                            u0
                        )
                    )
                )
            )
        )
        ;; Calculate bonus: (balance * bonus-rate) / 10000
        (/ (* balance bonus-rate) u10000)
    )
)

;; Update user tier based on holding period
(define-private (update-user-tier (user principal) (holding-period uint))
    (let
        (
            (tier
                (if (>= holding-period tier-gold-blocks)
                    "gold"
                    (if (>= holding-period tier-silver-blocks)
                        "silver"
                        (if (>= holding-period tier-bronze-blocks)
                            "bronze"
                            "none"
                        )
                    )
                )
            )
        )
        (map-set user-tier user tier)
        tier
    )
)
