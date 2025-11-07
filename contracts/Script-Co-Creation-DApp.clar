(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-voting-ended (err u105))
(define-constant err-already-voted (err u106))

(define-constant err-invalid-milestone (err u107))
(define-constant err-milestone-exists (err u108))

(define-constant err-invalid-rating (err u109))
(define-constant err-review-exists (err u110))
(define-constant err-script-not-complete (err u111))

(define-constant err-license-exists (err u112))
(define-constant err-license-expired (err u113))
(define-constant err-insufficient-payment (err u114))

(define-data-var license-id-nonce uint u0)

(define-data-var review-id-nonce uint u0)

(define-data-var milestone-id-nonce uint u0)

(define-data-var script-id-nonce uint u0)
(define-data-var proposal-id-nonce uint u0)

(define-map scripts
  uint
  {
    title: (string-ascii 100),
    creator: principal,
    total-revenue: uint,
    contributor-count: uint,
    created-at: uint
  }
)

(define-map contributors 
  { script-id: uint, contributor: principal }
  {
    contribution-percentage: uint,
    joined-at: uint
  }
)

(define-map proposals
  uint
  {
    script-id: uint,
    proposer: principal,
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    voting-end: uint,
    executed: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  bool
)

(define-public (create-script (title (string-ascii 100)))
  (let ((script-id (var-get script-id-nonce)))
    (map-set scripts script-id {
      title: title,
      creator: tx-sender,
      total-revenue: u0,
      contributor-count: u1,
      created-at: stacks-block-height
    })
    (map-set contributors { script-id: script-id, contributor: tx-sender } {
      contribution-percentage: u100,
      joined-at: stacks-block-height
    })
    (var-set script-id-nonce (+ script-id u1))
    (ok script-id)
  )
)

(define-public (join-script (script-id uint) (contribution-percentage uint))
  (let ((script-data (unwrap! (map-get? scripts script-id) err-not-found))
        (creator (get creator script-data)))
    (asserts! (is-eq tx-sender creator) err-unauthorized)
    (asserts! (is-none (map-get? contributors { script-id: script-id, contributor: tx-sender })) err-already-exists)
    (map-set contributors { script-id: script-id, contributor: tx-sender } {
      contribution-percentage: contribution-percentage,
      joined-at: stacks-block-height
    })
    (map-set scripts script-id (merge script-data {
      contributor-count: (+ (get contributor-count script-data) u1)
    }))
    (ok true)
  )
)

(define-public (create-proposal (script-id uint) (description (string-ascii 500)))
  (let ((proposal-id (var-get proposal-id-nonce))
        (script-data (unwrap! (map-get? scripts script-id) err-not-found)))
    (asserts! (is-some (map-get? contributors { script-id: script-id, contributor: tx-sender })) err-unauthorized)
    (map-set proposals proposal-id {
      script-id: script-id,
      proposer: tx-sender,
      description: description,
      votes-for: u0,
      votes-against: u0,
      voting-end: (+ stacks-block-height u144),
      executed: false
    })
    (var-set proposal-id-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-proposal (proposal-id uint) (vote-for bool))
  (let ((proposal-data (unwrap! (map-get? proposals proposal-id) err-not-found))
        (script-id (get script-id proposal-data)))
    (asserts! (is-some (map-get? contributors { script-id: script-id, contributor: tx-sender })) err-unauthorized)
    (asserts! (> (get voting-end proposal-data) stacks-block-height) err-voting-ended)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } vote-for)
    (if vote-for
      (map-set proposals proposal-id (merge proposal-data {
        votes-for: (+ (get votes-for proposal-data) u1)
      }))
      (map-set proposals proposal-id (merge proposal-data {
        votes-against: (+ (get votes-against proposal-data) u1)
      }))
    )
    (ok true)
  )
)

(define-public (add-revenue (script-id uint) (amount uint))
  (let ((script-data (unwrap! (map-get? scripts script-id) err-not-found)))
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set scripts script-id (merge script-data {
      total-revenue: (+ (get total-revenue script-data) amount)
    }))
    (ok true)
  )
)

(define-public (withdraw-revenue (script-id uint))
  (let ((script-data (unwrap! (map-get? scripts script-id) err-not-found))
        (contributor-data (unwrap! (map-get? contributors { script-id: script-id, contributor: tx-sender }) err-unauthorized))
        (total-revenue (get total-revenue script-data))
        (percentage (get contribution-percentage contributor-data))
        (amount (/ (* total-revenue percentage) u100)))
    (asserts! (> amount u0) err-invalid-amount)
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (map-set scripts script-id (merge script-data {
      total-revenue: (- total-revenue amount)
    }))
    (ok amount)
  )
)

(define-read-only (get-script (script-id uint))
  (map-get? scripts script-id)
)

(define-read-only (get-contributor (script-id uint) (contributor principal))
  (map-get? contributors { script-id: script-id, contributor: contributor })
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-script-id-nonce)
  (var-get script-id-nonce)
)

(define-read-only (get-proposal-id-nonce)
  (var-get proposal-id-nonce)
)


(define-map script-milestones
  uint
  {
    current-milestone: uint,
    first-draft-bonus: uint,
    revision-bonus: uint,
    final-script-bonus: uint,
    production-ready-bonus: uint
  }
)

(define-map milestones
  uint
  {
    script-id: uint,
    milestone-type: uint,
    achieved-by: principal,
    achieved-at: uint,
    bonus-percentage: uint
  }
)

(define-public (initialize-milestones (script-id uint))
  (let ((script-data (unwrap! (map-get? scripts script-id) err-not-found)))
    (asserts! (is-eq tx-sender (get creator script-data)) err-unauthorized)
    (asserts! (is-none (map-get? script-milestones script-id)) err-already-exists)
    (map-set script-milestones script-id {
      current-milestone: u0,
      first-draft-bonus: u5,
      revision-bonus: u10,
      final-script-bonus: u15,
      production-ready-bonus: u20
    })
    (ok true)
  )
)

(define-public (advance-milestone (script-id uint) (milestone-type uint))
  (let ((script-data (unwrap! (map-get? scripts script-id) err-not-found))
        (milestone-data (unwrap! (map-get? script-milestones script-id) err-not-found))
        (current-milestone (get current-milestone milestone-data))
        (milestone-id (var-get milestone-id-nonce)))
    (asserts! (is-some (map-get? contributors { script-id: script-id, contributor: tx-sender })) err-unauthorized)
    (asserts! (<= milestone-type u3) err-invalid-milestone)
    (asserts! (is-eq milestone-type (+ current-milestone u1)) err-invalid-milestone)
    (let ((bonus-percentage (if (is-eq milestone-type u0) (get first-draft-bonus milestone-data)
                            (if (is-eq milestone-type u1) (get revision-bonus milestone-data)
                            (if (is-eq milestone-type u2) (get final-script-bonus milestone-data)
                            (get production-ready-bonus milestone-data))))))
      (map-set milestones milestone-id {
        script-id: script-id,
        milestone-type: milestone-type,
        achieved-by: tx-sender,
        achieved-at: stacks-block-height,
        bonus-percentage: bonus-percentage
      })
      (map-set script-milestones script-id (merge milestone-data {
        current-milestone: milestone-type
      }))
      (var-set milestone-id-nonce (+ milestone-id u1))
      (ok milestone-id)
    )
  )
)

(define-public (claim-milestone-bonus (script-id uint) (milestone-id uint))
  (let ((milestone-data (unwrap! (map-get? milestones milestone-id) err-not-found))
        (contributor-data (unwrap! (map-get? contributors { script-id: script-id, contributor: tx-sender }) err-unauthorized))
        (current-percentage (get contribution-percentage contributor-data))
        (bonus-percentage (get bonus-percentage milestone-data)))
    (asserts! (is-eq script-id (get script-id milestone-data)) err-unauthorized)
    (asserts! (is-eq tx-sender (get achieved-by milestone-data)) err-unauthorized)
    (map-set contributors { script-id: script-id, contributor: tx-sender } (merge contributor-data {
      contribution-percentage: (+ current-percentage bonus-percentage)
    }))
    (ok true)
  )
)

(define-read-only (get-script-milestones (script-id uint))
  (map-get? script-milestones script-id)
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones milestone-id)
)

(define-read-only (get-milestone-id-nonce)
  (var-get milestone-id-nonce)
)


(define-map script-reviews
  uint
  {
    reviewer: principal,
    script-id: uint,
    rating: uint,
    comment: (string-ascii 300),
    created-at: uint
  }
)

(define-map script-ratings
  uint
  {
    total-rating: uint,
    review-count: uint,
    average-rating: uint
  }
)

(define-map reviewer-history
  { script-id: uint, reviewer: principal }
  bool
)

(define-public (submit-review (script-id uint) (rating uint) (comment (string-ascii 300)))
  (let ((script-data (unwrap! (map-get? scripts script-id) err-not-found))
        (milestone-data (unwrap! (map-get? script-milestones script-id) err-not-found))
        (review-id (var-get review-id-nonce)))
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (>= (get current-milestone milestone-data) u3) err-script-not-complete)
    (asserts! (not (is-eq tx-sender (get creator script-data))) err-unauthorized)
    (asserts! (is-none (map-get? reviewer-history { script-id: script-id, reviewer: tx-sender })) err-review-exists)
    
    (map-set script-reviews review-id {
      reviewer: tx-sender,
      script-id: script-id,
      rating: rating,
      comment: comment,
      created-at: stacks-block-height
    })
    
    (map-set reviewer-history { script-id: script-id, reviewer: tx-sender } true)
    
    (let ((current-ratings (default-to { total-rating: u0, review-count: u0, average-rating: u0 } 
                                     (map-get? script-ratings script-id)))
          (new-total (+ (get total-rating current-ratings) rating))
          (new-count (+ (get review-count current-ratings) u1)))
      (map-set script-ratings script-id {
        total-rating: new-total,
        review-count: new-count,
        average-rating: (/ new-total new-count)
      })
    )
    
    (var-set review-id-nonce (+ review-id u1))
    (ok review-id)
  )
)

(define-read-only (get-script-rating (script-id uint))
  (map-get? script-ratings script-id)
)

(define-read-only (get-review (review-id uint))
  (map-get? script-reviews review-id)
)

(define-read-only (get-review-id-nonce)
  (var-get review-id-nonce)
)

(define-read-only (has-reviewed (script-id uint) (reviewer principal))
  (is-some (map-get? reviewer-history { script-id: script-id, reviewer: reviewer }))
)


(define-map script-licenses
  uint
  {
    licensee: principal,
    license-fee: uint,
    royalty-percentage: uint,
    start-block: uint,
    duration-blocks: uint,
    active: bool
  }
)

(define-map license-payments
  uint
  {
    script-id: uint,
    payer: principal,
    amount: uint,
    payment-type: (string-ascii 20),
    paid-at: uint
  }
)

(define-public (purchase-license (script-id uint) (license-fee uint) (duration-blocks uint))
  (let ((script-data (unwrap! (map-get? scripts script-id) err-not-found))
        (existing-license (map-get? script-licenses script-id)))
    (asserts! (> license-fee u0) err-invalid-amount)
    (asserts! (> duration-blocks u0) err-invalid-amount)
    (asserts! (is-none existing-license) err-license-exists)
    (try! (stx-transfer? license-fee tx-sender (as-contract tx-sender)))
    (map-set script-licenses script-id {
      licensee: tx-sender,
      license-fee: license-fee,
      royalty-percentage: u10,
      start-block: stacks-block-height,
      duration-blocks: duration-blocks,
      active: true
    })
    (map-set scripts script-id (merge script-data {
      total-revenue: (+ (get total-revenue script-data) license-fee)
    }))
    (let ((payment-id (var-get license-id-nonce)))
      (map-set license-payments payment-id {
        script-id: script-id,
        payer: tx-sender,
        amount: license-fee,
        payment-type: "license-fee",
        paid-at: stacks-block-height
      })
      (var-set license-id-nonce (+ payment-id u1))
      (ok payment-id)
    )
  )
)

(define-read-only (get-script-license (script-id uint))
  (map-get? script-licenses script-id)
)

(define-read-only (get-license-payment (payment-id uint))
  (map-get? license-payments payment-id)
)

(define-read-only (is-license-active (script-id uint))
  (match (map-get? script-licenses script-id)
    license-data
      (let ((expiry-block (+ (get start-block license-data) (get duration-blocks license-data))))
        (and (get active license-data) (< stacks-block-height expiry-block)))
    false
  )
)


(define-data-var version-id-nonce uint u0)

(define-map script-versions
  uint
  {
    script-id: uint,
    version-name: (string-ascii 50),
    created-by: principal,
    created-at: uint,
    snapshot-block: uint,
    contributor-count-snapshot: uint,
    total-revenue-snapshot: uint,
    description: (string-ascii 200)
  }
)

(define-map version-history
  { script-id: uint, version-number: uint }
  uint
)

(define-map script-version-count
  uint
  uint
)

(define-public (create-version 
    (script-id uint) 
    (version-name (string-ascii 50)) 
    (description (string-ascii 200)))
  (let ((script-data (unwrap! (map-get? scripts script-id) err-not-found))
        (version-id (var-get version-id-nonce))
        (current-count (default-to u0 (map-get? script-version-count script-id))))
    (asserts! (is-some (map-get? contributors { script-id: script-id, contributor: tx-sender })) err-unauthorized)
    (map-set script-versions version-id {
      script-id: script-id,
      version-name: version-name,
      created-by: tx-sender,
      created-at: stacks-block-height,
      snapshot-block: stacks-block-height,
      contributor-count-snapshot: (get contributor-count script-data),
      total-revenue-snapshot: (get total-revenue script-data),
      description: description
    })
    (map-set version-history { script-id: script-id, version-number: current-count } version-id)
    (map-set script-version-count script-id (+ current-count u1))
    (var-set version-id-nonce (+ version-id u1))
    (ok version-id)
  )
)

(define-read-only (get-version (version-id uint))
  (map-get? script-versions version-id)
)

(define-read-only (get-script-version-by-number (script-id uint) (version-number uint))
  (match (map-get? version-history { script-id: script-id, version-number: version-number })
    vid (map-get? script-versions vid)
    none
  )
)

(define-read-only (get-script-version-count (script-id uint))
  (default-to u0 (map-get? script-version-count script-id))
)

(define-read-only (get-version-id-nonce)
  (var-get version-id-nonce)
)