;; title: BtcVault
;; version: 1.0.0
;; summary: A segregated AMM providing tokenized vault services for sBTC
;; description: Allows users to deposit sBTC and earn yield. Assets are secured by on-chain smart contracts.

;; traits
;;

;; token definitions
;; Vault token - represents shares in the vault
(define-fungible-token vault-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-vault-paused (err u103))
(define-constant err-transfer-failed (err u104))
(define-constant err-zero-amount (err u105))
(define-constant err-slippage-too-high (err u106))

;; Minimum deposit amount (0.001 sBTC)
(define-constant min-deposit u100000)

;; Fee basis points (100 = 1%)
(define-constant withdrawal-fee-bps u50)
(define-constant fee-denominator u10000)

;; data vars
;;
(define-data-var vault-paused bool false)
(define-data-var total-sbtc-deposited uint u0)
(define-data-var total-yield-earned uint u0)
(define-data-var vault-token-supply uint u0)

;; data maps
;;
(define-map user-deposits principal uint)
(define-map user-vault-shares principal uint)
(define-map user-last-deposit-height principal uint)

;; private functions
;;

;; Calculate vault token shares to mint based on deposit amount
(define-private (calculate-shares-to-mint (amount uint))
    (let (
        (current-supply (var-get vault-token-supply))
        (total-assets (var-get total-sbtc-deposited))
    )
    (if (is-eq current-supply u0)
        ;; First deposit: 1:1 ratio
        amount
        ;; Subsequent deposits: proportional to pool share
        (/ (* amount current-supply) total-assets)
    ))
)

;; Calculate sBTC to return based on vault token shares
(define-private (calculate-sbtc-from-shares (shares uint))
    (let (
        (current-supply (var-get vault-token-supply))
        (total-assets (var-get total-sbtc-deposited))
    )
    (if (is-eq current-supply u0)
        u0
        (/ (* shares total-assets) current-supply)
    ))
)

;; Calculate withdrawal fee
(define-private (calculate-withdrawal-fee (amount uint))
    (/ (* amount withdrawal-fee-bps) fee-denominator)
)

;; public functions
;;

;; Deposit sBTC into the vault and receive vault tokens
(define-public (deposit (amount uint))
    (let (
        (sender tx-sender)
        (shares-to-mint (calculate-shares-to-mint amount))
        (current-deposit (default-to u0 (map-get? user-deposits sender)))
        (current-shares (default-to u0 (map-get? user-vault-shares sender)))
    )
    ;; Validations
    (asserts! (not (var-get vault-paused)) err-vault-paused)
    (asserts! (> amount u0) err-zero-amount)
    (asserts! (>= amount min-deposit) err-invalid-amount)

    ;; Note: In production, this would transfer actual sBTC tokens using stx-transfer?
    ;; or a trait call to the sBTC contract. For this implementation, we're tracking
    ;; the deposit amounts in the contract state.

    ;; Update state
    (map-set user-deposits sender (+ current-deposit amount))
    (map-set user-vault-shares sender (+ current-shares shares-to-mint))
    (map-set user-last-deposit-height sender stacks-block-height)

    ;; Mint vault tokens to user
    (try! (ft-mint? vault-token shares-to-mint sender))

    ;; Update global state
    (var-set total-sbtc-deposited (+ (var-get total-sbtc-deposited) amount))
    (var-set vault-token-supply (+ (var-get vault-token-supply) shares-to-mint))

    (ok {
        deposited: amount,
        shares-minted: shares-to-mint,
        total-shares: (+ current-shares shares-to-mint)
    })
    )
)

;; Withdraw sBTC from the vault by burning vault tokens
(define-public (withdraw (shares uint))
    (let (
        (sender tx-sender)
        (sbtc-amount (calculate-sbtc-from-shares shares))
        (fee (calculate-withdrawal-fee sbtc-amount))
        (amount-after-fee (- sbtc-amount fee))
        (current-shares (default-to u0 (map-get? user-vault-shares sender)))
    )
    ;; Validations
    (asserts! (not (var-get vault-paused)) err-vault-paused)
    (asserts! (> shares u0) err-zero-amount)
    (asserts! (>= current-shares shares) err-insufficient-balance)

    ;; Burn vault tokens from user
    (try! (ft-burn? vault-token shares sender))

    ;; Update user state
    (map-set user-vault-shares sender (- current-shares shares))

    ;; Update global state
    (var-set total-sbtc-deposited (- (var-get total-sbtc-deposited) sbtc-amount))
    (var-set vault-token-supply (- (var-get vault-token-supply) shares))

    ;; Note: In production, this would transfer actual sBTC tokens back to the user

    (ok {
        shares-burned: shares,
        sbtc-returned: amount-after-fee,
        fee-charged: fee
    })
    )
)

;; Add yield to the vault (only contract owner)
;; This simulates yield generation from AMM activities
(define-public (add-yield (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-zero-amount)

        ;; Add yield to total deposits (increasing vault value)
        (var-set total-sbtc-deposited (+ (var-get total-sbtc-deposited) amount))
        (var-set total-yield-earned (+ (var-get total-yield-earned) amount))

        (ok amount)
    )
)

;; Emergency pause function (only contract owner)
(define-public (set-vault-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set vault-paused paused)
        (ok paused)
    )
)

;; read only functions
;;

;; Get user's vault token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance vault-token account))
)

;; Get user's deposit information
(define-read-only (get-user-deposit (account principal))
    (ok {
        total-deposited: (default-to u0 (map-get? user-deposits account)),
        vault-shares: (default-to u0 (map-get? user-vault-shares account)),
        last-deposit-height: (default-to u0 (map-get? user-last-deposit-height account))
    })
)

;; Get vault statistics
(define-read-only (get-vault-stats)
    (ok {
        total-sbtc-deposited: (var-get total-sbtc-deposited),
        total-yield-earned: (var-get total-yield-earned),
        vault-token-supply: (var-get vault-token-supply),
        is-paused: (var-get vault-paused)
    })
)

;; Calculate how much sBTC a user would receive for their shares
(define-read-only (preview-withdraw (shares uint))
    (let (
        (sbtc-amount (calculate-sbtc-from-shares shares))
        (fee (calculate-withdrawal-fee sbtc-amount))
    )
    (ok {
        sbtc-amount: sbtc-amount,
        fee: fee,
        amount-after-fee: (- sbtc-amount fee)
    })
    )
)

;; Calculate how many shares would be minted for a deposit
(define-read-only (preview-deposit (amount uint))
    (ok (calculate-shares-to-mint amount))
)

;; Get the exchange rate (sBTC per vault token)
(define-read-only (get-exchange-rate)
    (let (
        (supply (var-get vault-token-supply))
        (assets (var-get total-sbtc-deposited))
    )
    (if (is-eq supply u0)
        (ok u1000000) ;; 1:1 ratio (scaled by 1e6 for precision)
        (ok (/ (* assets u1000000) supply))
    ))
)

;; Check if vault is paused
(define-read-only (is-paused)
    (ok (var-get vault-paused))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)
