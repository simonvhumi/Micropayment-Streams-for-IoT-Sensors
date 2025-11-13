(define-constant ERR-NOT-FOUND (err u100))
(define-constant ERR-UNAUTHORIZED (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-STREAM-ACTIVE (err u103))
(define-constant ERR-STREAM-INACTIVE (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))

(define-data-var contract-owner principal tx-sender)
(define-data-var next-sensor-id uint u1)
(define-data-var next-stream-id uint u1)

(define-map sensors
  {sensor-id: uint}
  {
    owner: principal,
    name: (string-ascii 64),
    location: (string-ascii 128),
    data-type: (string-ascii 32),
    rate-per-block: uint,
    active: bool
  }
)

(define-map streams
  {stream-id: uint}
  {
    sensor-id: uint,
    subscriber: principal,
    rate-per-block: uint,
    start-block: uint,
    end-block: (optional uint),
    total-deposited: uint,
    total-withdrawn: uint,
    active: bool,
    settled: bool
  }
)

(define-map sensor-balances
  {sensor-id: uint}
  uint
)

(define-public (register-sensor (name (string-ascii 64)) (location (string-ascii 128)) (data-type (string-ascii 32)) (rate-per-block uint))
  (let
    ((sensor-id (var-get next-sensor-id)))
    (asserts! (> rate-per-block u0) ERR-INVALID-AMOUNT)
    (map-set sensors
      {sensor-id: sensor-id}
      {
        owner: tx-sender,
        name: name,
        location: location,
        data-type: data-type,
        rate-per-block: rate-per-block,
        active: true
      }
    )
    (var-set next-sensor-id (+ sensor-id u1))
    (ok sensor-id)
  )
)

(define-public (create-stream (sensor-id uint) (duration-blocks uint))
  (let
    ((stream-id (var-get next-stream-id))
     (sensor-data (unwrap! (map-get? sensors {sensor-id: sensor-id}) ERR-NOT-FOUND))
     (rate (get rate-per-block sensor-data))
     (total-cost (* rate duration-blocks))
     (current-block stacks-block-height))
    (asserts! (get active sensor-data) ERR-STREAM-INACTIVE)
    (asserts! (>= (stx-get-balance tx-sender) total-cost) ERR-INSUFFICIENT-FUNDS)
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    (map-set streams
      {stream-id: stream-id}
      {
        sensor-id: sensor-id,
        subscriber: tx-sender,
        rate-per-block: rate,
        start-block: current-block,
        end-block: (some (+ current-block duration-blocks)),
        total-deposited: total-cost,
        total-withdrawn: u0,
        active: true,
        settled: false
      }
    )
    (var-set next-stream-id (+ stream-id u1))
    (ok stream-id)
  )
)

(define-public (create-unlimited-stream (sensor-id uint) (initial-deposit uint))
  (let
    ((stream-id (var-get next-stream-id))
     (sensor-data (unwrap! (map-get? sensors {sensor-id: sensor-id}) ERR-NOT-FOUND))
     (rate (get rate-per-block sensor-data))
     (current-block stacks-block-height))
    (asserts! (get active sensor-data) ERR-STREAM-INACTIVE)
    (asserts! (> initial-deposit u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (stx-get-balance tx-sender) initial-deposit) ERR-INSUFFICIENT-FUNDS)
    (try! (stx-transfer? initial-deposit tx-sender (as-contract tx-sender)))
    (map-set streams
      {stream-id: stream-id}
      {
        sensor-id: sensor-id,
        subscriber: tx-sender,
        rate-per-block: rate,
        start-block: current-block,
        end-block: none,
        total-deposited: initial-deposit,
        total-withdrawn: u0,
        active: true,
        settled: false
      }
    )
    (var-set next-stream-id (+ stream-id u1))
    (ok stream-id)
  )
)

(define-public (top-up-stream (stream-id uint) (amount uint))
  (let
    ((stream-data (unwrap! (map-get? streams {stream-id: stream-id}) ERR-NOT-FOUND)))
    (asserts! (is-eq (get subscriber stream-data) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (get active stream-data) ERR-STREAM-INACTIVE)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set streams
      {stream-id: stream-id}
      (merge stream-data {total-deposited: (+ (get total-deposited stream-data) amount)})
    )
    (ok true)
  )
)

(define-public (pause-stream (stream-id uint))
  (let
    ((stream-data (unwrap! (map-get? streams {stream-id: stream-id}) ERR-NOT-FOUND)))
    (asserts! (is-eq (get subscriber stream-data) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (get active stream-data) ERR-STREAM-INACTIVE)
    (map-set streams
      {stream-id: stream-id}
      (merge stream-data {active: false})
    )
    (ok true)
  )
)

(define-public (resume-stream (stream-id uint))
  (let
    ((stream-data (unwrap! (map-get? streams {stream-id: stream-id}) ERR-NOT-FOUND)))
    (asserts! (is-eq (get subscriber stream-data) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (get active stream-data)) ERR-STREAM-ACTIVE)
    (map-set streams
      {stream-id: stream-id}
      (merge stream-data {active: true})
    )
    (ok true)
  )
)

(define-public (withdraw-earnings (sensor-id uint))
  (let
    ((sensor-data (unwrap! (map-get? sensors {sensor-id: sensor-id}) ERR-NOT-FOUND))
     (available (calculate-available-earnings sensor-id)))
    (asserts! (is-eq (get owner sensor-data) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (> available u0) ERR-INVALID-AMOUNT)
    (try! (as-contract (stx-transfer? available tx-sender (get owner sensor-data))))
    (map-set sensor-balances {sensor-id: sensor-id} u0)
    (ok available)
  )
)

(define-read-only (calculate-available-earnings (sensor-id uint))
  (default-to u0 (map-get? sensor-balances {sensor-id: sensor-id}))
)



(define-read-only (get-sensor-info (sensor-id uint))
  (map-get? sensors {sensor-id: sensor-id})
)

(define-read-only (get-stream-info (stream-id uint))
  (map-get? streams {stream-id: stream-id})
)

(define-read-only (get-stream-status (stream-id uint))
  (match (map-get? streams {stream-id: stream-id})
    stream-data
    (let
      ((current-block stacks-block-height)
       (blocks-active (- current-block (get start-block stream-data)))
       (earned (* blocks-active (get rate-per-block stream-data)))
       (remaining (- (get total-deposited stream-data) earned)))
      (ok {
        active: (get active stream-data),
        blocks-active: blocks-active,
        earned: earned,
        remaining: remaining,
        exhausted: (<= remaining u0)
      }))
    ERR-NOT-FOUND
  )
)

(define-constant ERR-ALREADY-SETTLED (err u106))

(define-read-only (calculate-settlement (stream-id uint))
  (match (map-get? streams {stream-id: stream-id})
    stream-data
    (let
      ((current-block stacks-block-height)
       (blocks-elapsed (- current-block (get start-block stream-data)))
       (earned-amount (* blocks-elapsed (get rate-per-block stream-data)))
       (actual-earned (if (> earned-amount (get total-deposited stream-data))
                          (get total-deposited stream-data)
                          earned-amount))
       (refund-amount (- (get total-deposited stream-data) actual-earned)))
      (ok {
        earned: actual-earned,
        refund: refund-amount,
        sensor-id: (get sensor-id stream-data),
        subscriber: (get subscriber stream-data)
      }))
    ERR-NOT-FOUND
  )
)

(define-public (settle-stream (stream-id uint))
  (let
    ((stream-data (unwrap! (map-get? streams {stream-id: stream-id}) ERR-NOT-FOUND))
     (sensor-data (unwrap! (map-get? sensors {sensor-id: (get sensor-id stream-data)}) ERR-NOT-FOUND))
     (settlement (unwrap! (calculate-settlement stream-id) ERR-NOT-FOUND))
     (earned (get earned settlement))
     (refund (get refund settlement))
     (sensor-owner (get owner sensor-data))
     (current-balance (default-to u0 (map-get? sensor-balances {sensor-id: (get sensor-id stream-data)}))))
    (asserts! (not (get settled stream-data)) ERR-ALREADY-SETTLED)
    (asserts! (or (is-eq tx-sender (get subscriber stream-data)) 
                  (is-eq tx-sender sensor-owner)) 
              ERR-UNAUTHORIZED)
    (map-set sensor-balances 
      {sensor-id: (get sensor-id stream-data)} 
      (+ current-balance earned))
    (if (> refund u0)
      (try! (as-contract (stx-transfer? refund tx-sender (get subscriber stream-data))))
      true
    )
    (map-set streams
      {stream-id: stream-id}
      (merge stream-data {settled: true, active: false})
    )
    (ok {earned: earned, refunded: refund})
  )
)


(define-constant ERR-CANNOT-TRANSFER-SETTLED (err u107))

(define-map stream-transfers
  {stream-id: uint, transfer-index: uint}
  {
    from: principal,
    to: principal,
    transferred-at: uint
  }
)

(define-map stream-transfer-count
  {stream-id: uint}
  uint
)

(define-public (transfer-stream (stream-id uint) (new-owner principal))
  (let
    ((stream-data (unwrap! (map-get? streams {stream-id: stream-id}) ERR-NOT-FOUND))
     (transfer-count (default-to u0 (map-get? stream-transfer-count {stream-id: stream-id})))
     (current-block stacks-block-height))
    (asserts! (is-eq (get subscriber stream-data) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (get settled stream-data)) ERR-CANNOT-TRANSFER-SETTLED)
    (asserts! (not (is-eq tx-sender new-owner)) ERR-UNAUTHORIZED)
    (map-set streams
      {stream-id: stream-id}
      (merge stream-data {subscriber: new-owner})
    )
    (map-set stream-transfers
      {stream-id: stream-id, transfer-index: transfer-count}
      {
        from: tx-sender,
        to: new-owner,
        transferred-at: current-block
      }
    )
    (map-set stream-transfer-count
      {stream-id: stream-id}
      (+ transfer-count u1)
    )
    (ok true)
  )
)

(define-read-only (get-transfer-history (stream-id uint) (transfer-index uint))
  (map-get? stream-transfers {stream-id: stream-id, transfer-index: transfer-index})
)

(define-read-only (count-transfers (stream-id uint))
  (default-to u0 (map-get? stream-transfer-count {stream-id: stream-id}))
)