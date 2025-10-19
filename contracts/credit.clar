;; EcoToken - Decentralized Renewable Energy Credit Trading Platform

(define-constant admin tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-insufficient-credits (err u101))
(define-constant err-tx-failed (err u102))
(define-constant err-bad-price (err u103))
(define-constant err-bad-quantity (err u104))
(define-constant err-bad-percentage (err u105))
(define-constant err-buyback-failed (err u106))
(define-constant err-self-trade (err u107))
(define-constant err-cap-exceeded (err u108))
(define-constant err-invalid-cap (err u109))
(define-constant err-locked (err u110))
(define-constant err-not-verified (err u111))
(define-constant err-already-verified (err u112))
(define-constant err-reward-failed (err u113))

(define-data-var credit-value uint u100)
(define-data-var max-credits-per-holder uint u10000)
(define-data-var platform-fee uint u5)
(define-data-var buyback-percentage uint u90)
(define-data-var global-credit-cap uint u1000000)
(define-data-var total-credits-issued uint u0)
(define-data-var staking-reward-rate uint u10)
(define-data-var verification-reward uint u50)

(define-map holder-credits principal uint)
(define-map holder-funds principal uint)
(define-map credit-listings {holder: principal} {quantity: uint, rate: uint})
(define-map staked-credits principal {amount: uint, block-height: uint})
(define-map verified-holders principal bool)
(define-map holder-reputation principal uint)
(define-map locked-credits principal {amount: uint, unlock-height: uint})

(define-private (compute-fee (total uint))
  (/ (* total (var-get platform-fee)) u100))

(define-private (compute-buyback (qty uint))
  (/ (* qty (var-get credit-value) (var-get buyback-percentage)) u100))

(define-private (adjust-credit-supply (delta int))
  (let ((current (var-get total-credits-issued))
        (updated (if (< delta 0)
                    (if (>= current (to-uint (- 0 delta)))
                        (- current (to-uint (- 0 delta))) u0)
                    (+ current (to-uint delta)))))
    (asserts! (<= updated (var-get global-credit-cap)) err-cap-exceeded)
    (var-set total-credits-issued updated)
    (ok true)))

(define-public (update-credit-value (new-value uint))
  (begin
    (asserts! (is-eq tx-sender admin) err-unauthorized)
    (asserts! (> new-value u0) err-bad-price)
    (var-set credit-value new-value)
    (ok true)))

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender admin) err-unauthorized)
    (asserts! (<= new-fee u100) err-bad-percentage)
    (var-set platform-fee new-fee)
    (ok true)))

(define-public (update-buyback-percentage (new-pct uint))
  (begin
    (asserts! (is-eq tx-sender admin) err-unauthorized)
    (asserts! (<= new-pct u100) err-bad-percentage)
    (var-set buyback-percentage new-pct)
    (ok true)))

(define-public (update-global-cap (new-cap uint))
  (begin
    (asserts! (is-eq tx-sender admin) err-unauthorized)
    (asserts! (>= new-cap (var-get total-credits-issued)) err-invalid-cap)
    (var-set global-credit-cap new-cap)
    (ok true)))

(define-public (list-credits (qty uint) (rate uint))
  (let ((balance (default-to u0 (map-get? holder-credits tx-sender)))
        (current-listing (get quantity (default-to {quantity: u0, rate: u0} 
                         (map-get? credit-listings {holder: tx-sender}))))
        (new-listing (+ qty current-listing)))
    (asserts! (> qty u0) err-bad-quantity)
    (asserts! (> rate u0) err-bad-price)
    (asserts! (>= balance new-listing) err-insufficient-credits)
    (try! (adjust-credit-supply (to-int qty)))
    (map-set credit-listings {holder: tx-sender} {quantity: new-listing, rate: rate})
    (ok true)))

(define-public (delist-credits (qty uint))
  (let ((listing (get quantity (default-to {quantity: u0, rate: u0} 
                 (map-get? credit-listings {holder: tx-sender})))))
    (asserts! (>= listing qty) err-insufficient-credits)
    (try! (adjust-credit-supply (to-int (- qty))))
    (map-set credit-listings {holder: tx-sender}
             {quantity: (- listing qty),
              rate: (get rate (default-to {quantity: u0, rate: u0} 
                     (map-get? credit-listings {holder: tx-sender})))})
    (ok true)))

(define-public (purchase-credits (vendor principal) (qty uint))
  (let ((listing (default-to {quantity: u0, rate: u0} 
                 (map-get? credit-listings {holder: vendor})))
        (base-cost (* qty (get rate listing)))
        (fee (compute-fee base-cost))
        (total (+ base-cost fee))
        (vendor-credits (default-to u0 (map-get? holder-credits vendor)))
        (buyer-funds (default-to u0 (map-get? holder-funds tx-sender)))
        (vendor-funds (default-to u0 (map-get? holder-funds vendor)))
        (admin-funds (default-to u0 (map-get? holder-funds admin))))
    (asserts! (not (is-eq tx-sender vendor)) err-self-trade)
    (asserts! (> qty u0) err-bad-quantity)
    (asserts! (>= (get quantity listing) qty) err-insufficient-credits)
    (asserts! (>= vendor-credits qty) err-insufficient-credits)
    (asserts! (>= buyer-funds total) err-insufficient-credits)
    (map-set holder-credits vendor (- vendor-credits qty))
    (map-set credit-listings {holder: vendor}
             {quantity: (- (get quantity listing) qty), rate: (get rate listing)})
    (map-set holder-funds tx-sender (- buyer-funds total))
    (map-set holder-credits tx-sender 
             (+ (default-to u0 (map-get? holder-credits tx-sender)) qty))
    (map-set holder-funds vendor (+ vendor-funds base-cost))
    (map-set holder-funds admin (+ admin-funds fee))
    (map-set holder-reputation vendor (+ (default-to u0 (map-get? holder-reputation vendor)) u1))
    (ok true)))

(define-public (buyback-credits (qty uint))
  (let ((user-credits (default-to u0 (map-get? holder-credits tx-sender)))
        (buyback-amt (compute-buyback qty))
        (admin-funds (default-to u0 (map-get? holder-funds admin))))
    (asserts! (> qty u0) err-bad-quantity)
    (asserts! (>= user-credits qty) err-insufficient-credits)
    (asserts! (>= admin-funds buyback-amt) err-buyback-failed)
    (map-set holder-credits tx-sender (- user-credits qty))
    (map-set holder-funds tx-sender 
             (+ (default-to u0 (map-get? holder-funds tx-sender)) buyback-amt))
    (map-set holder-funds admin (- admin-funds buyback-amt))
    (map-set holder-credits admin 
             (+ (default-to u0 (map-get? holder-credits admin)) qty))
    (try! (adjust-credit-supply (to-int (- qty))))
    (ok true)))

;; NEW FUNCTION 1: Stake credits to earn rewards
(define-public (stake-credits (qty uint))
  (let ((user-credits (default-to u0 (map-get? holder-credits tx-sender)))
        (current-stake (get amount (default-to {amount: u0, block-height: u0} 
                        (map-get? staked-credits tx-sender)))))
    (asserts! (> qty u0) err-bad-quantity)
    (asserts! (>= user-credits qty) err-insufficient-credits)
    (map-set holder-credits tx-sender (- user-credits qty))
    (map-set staked-credits tx-sender 
             {amount: (+ current-stake qty), block-height: block-height})
    (ok true)))

;; NEW FUNCTION 2: Unstake credits and claim rewards
(define-public (unstake-credits (qty uint))
  (let ((stake-info (default-to {amount: u0, block-height: u0} 
                     (map-get? staked-credits tx-sender)))
        (staked-amount (get amount stake-info))
        (stake-duration (- block-height (get block-height stake-info)))
        (reward (/ (* qty (var-get staking-reward-rate) stake-duration) u10000))
        (admin-funds (default-to u0 (map-get? holder-funds admin))))
    (asserts! (> qty u0) err-bad-quantity)
    (asserts! (>= staked-amount qty) err-insufficient-credits)
    (asserts! (>= admin-funds reward) err-reward-failed)
    (map-set staked-credits tx-sender 
             {amount: (- staked-amount qty), block-height: block-height})
    (map-set holder-credits tx-sender 
             (+ (default-to u0 (map-get? holder-credits tx-sender)) qty))
    (map-set holder-funds tx-sender 
             (+ (default-to u0 (map-get? holder-funds tx-sender)) reward))
    (map-set holder-funds admin (- admin-funds reward))
    (ok true)))

;; NEW FUNCTION 3: Lock credits for a period (get better rates)
(define-public (lock-credits (qty uint) (blocks uint))
  (let ((user-credits (default-to u0 (map-get? holder-credits tx-sender)))
        (current-lock (get amount (default-to {amount: u0, unlock-height: u0} 
                       (map-get? locked-credits tx-sender)))))
    (asserts! (> qty u0) err-bad-quantity)
    (asserts! (> blocks u0) err-bad-quantity)
    (asserts! (>= user-credits qty) err-insufficient-credits)
    (map-set holder-credits tx-sender (- user-credits qty))
    (map-set locked-credits tx-sender 
             {amount: (+ current-lock qty), unlock-height: (+ block-height blocks)})
    (ok true)))

;; NEW FUNCTION 4: Unlock credits after lock period expires
(define-public (unlock-credits)
  (let ((lock-info (default-to {amount: u0, unlock-height: u0} 
                    (map-get? locked-credits tx-sender)))
        (locked-amount (get amount lock-info))
        (unlock-height (get unlock-height lock-info)))
    (asserts! (>= block-height unlock-height) err-locked)
    (asserts! (> locked-amount u0) err-bad-quantity)
    (map-set holder-credits tx-sender 
             (+ (default-to u0 (map-get? holder-credits tx-sender)) locked-amount))
    (map-set locked-credits tx-sender {amount: u0, unlock-height: u0})
    (ok true)))

;; NEW FUNCTION 5: Verify holder (admin only) - gives reputation boost
(define-public (verify-holder (holder principal))
  (begin
    (asserts! (is-eq tx-sender admin) err-unauthorized)
    (asserts! (not (default-to false (map-get? verified-holders holder))) err-already-verified)
    (map-set verified-holders holder true)
    (map-set holder-reputation holder 
             (+ (default-to u0 (map-get? holder-reputation holder)) u100))
    (map-set holder-funds holder 
             (+ (default-to u0 (map-get? holder-funds holder)) (var-get verification-reward)))
    (ok true)))

;; NEW FUNCTION 6: Batch transfer credits to multiple recipients
(define-public (batch-transfer (recipients (list 10 {recipient: principal, amount: uint})))
  (let ((sender-credits (default-to u0 (map-get? holder-credits tx-sender)))
        (total-amount (fold + (map get-transfer-amount recipients) u0)))
    (asserts! (>= sender-credits total-amount) err-insufficient-credits)
    (map-set holder-credits tx-sender (- sender-credits total-amount))
    (ok (map process-transfer recipients))))

(define-private (get-transfer-amount (transfer {recipient: principal, amount: uint}))
  (get amount transfer))

(define-private (process-transfer (transfer {recipient: principal, amount: uint}))
  (let ((recipient (get recipient transfer))
        (amount (get amount transfer))
        (recipient-credits (default-to u0 (map-get? holder-credits recipient))))
    (map-set holder-credits recipient (+ recipient-credits amount))
    true))

;; Read-only functions
(define-read-only (get-credit-value)
  (ok (var-get credit-value)))

(define-read-only (get-platform-fee)
  (ok (var-get platform-fee)))

(define-read-only (get-buyback-percentage)
  (ok (var-get buyback-percentage)))

(define-read-only (get-holder-credits (holder principal))
  (ok (default-to u0 (map-get? holder-credits holder))))

(define-read-only (get-holder-funds (holder principal))
  (ok (default-to u0 (map-get? holder-funds holder))))

(define-read-only (get-credit-listing (holder principal))
  (ok (default-to {quantity: u0, rate: u0} (map-get? credit-listings {holder: holder}))))

(define-read-only (get-max-credits-per-holder)
  (ok (var-get max-credits-per-holder)))

(define-read-only (get-total-credits-issued)
  (ok (var-get total-credits-issued)))

(define-read-only (get-global-credit-cap)
  (ok (var-get global-credit-cap)))

(define-read-only (get-staked-credits (holder principal))
  (ok (default-to {amount: u0, block-height: u0} (map-get? staked-credits holder))))

(define-read-only (get-locked-credits (holder principal))
  (ok (default-to {amount: u0, unlock-height: u0} (map-get? locked-credits holder))))

(define-read-only (get-holder-reputation (holder principal))
  (ok (default-to u0 (map-get? holder-reputation holder))))

(define-read-only (is-verified (holder principal))
  (ok (default-to false (map-get? verified-holders holder))))

(define-public (set-max-credits-per-holder (new-max uint))
  (begin
    (asserts! (is-eq tx-sender admin) err-unauthorized)
    (asserts! (> new-max u0) err-bad-quantity)
    (var-set max-credits-per-holder new-max)
    (ok true)))

(define-public (set-staking-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender admin) err-unauthorized)
    (asserts! (<= new-rate u100) err-bad-percentage)
    (var-set staking-reward-rate new-rate)
    (ok true)))

(define-public (set-verification-reward (new-reward uint))
  (begin
    (asserts! (is-eq tx-sender admin) err-unauthorized)
    (asserts! (> new-reward u0) err-bad-quantity)
    (var-set verification-reward new-reward)
    (ok true)))