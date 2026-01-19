(define-constant CONTRACT_OWNER tx-sender)

(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_ALREADY_REGISTERED (err u2))
(define-constant ERR_NOT_REGISTERED (err u3))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u4))
(define-constant ERR_ALREADY_VOTED (err u5))
(define-constant ERR_INSUFFICIENT_FUNDS (err u6))
(define-constant ERR_PROPOSAL_EXPIRED (err u7))
(define-constant ERR_PROPOSAL_NOT_APPROVED (err u8))
(define-constant ERR_INVALID_AMOUNT (err u9))
(define-constant ERR_MILESTONE_NOT_FOUND (err u10))
(define-constant ERR_MILESTONE_ALREADY_RELEASED (err u11))
(define-constant ERR_NOT_RECIPIENT (err u12))
(define-constant ERR_SELF_DELEGATION (err u13))
(define-constant ERR_DELEGATE_NOT_REGISTERED (err u14))
(define-constant ERR_PROPOSAL_CANCELED (err u15))

(define-data-var proposal-counter uint u0)
(define-data-var total-funds uint u0)
(define-data-var voting-period uint u1440)
(define-data-var milestone-counter uint u0)

(define-map students principal bool)

(define-map delegations
  principal
  {delegate: principal, delegated-at: uint}
)

(define-map proposals
  uint
  {
    recipient: principal,
    amount: uint,
    description: (string-ascii 256),
    proposer: principal,
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    executed: bool
  }
)

(define-map canceled-proposals
  uint
  bool
)

(define-map student-votes
  {proposal-id: uint, voter: principal}
  {vote: bool, voted-at: uint}
)

(define-map milestones
  uint
  {
    proposal-id: uint,
    recipient: principal,
    amount: uint,
    description: (string-ascii 256),
    released: bool,
    created-at: uint
  }
)

(define-map proposal-milestones
  uint
  {milestone-ids: (list 10 uint)}
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-student (student principal))
  (default-to false (map-get? students student))
)

(define-read-only (get-total-funds)
  (var-get total-funds)
)

(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

(define-read-only (get-student-vote (proposal-id uint) (voter principal))
  (map-get? student-votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones milestone-id)
)

(define-read-only (get-proposal-milestones (proposal-id uint))
  (map-get? proposal-milestones proposal-id)
)

(define-read-only (get-delegation (student principal))
  (map-get? delegations student)
)

(define-read-only (is-proposal-canceled (proposal-id uint))
  (default-to false (map-get? canceled-proposals proposal-id))
)

(define-read-only (get-effective-voter (voter principal))
  (match (get-delegation voter)
    delegation (get delegate delegation)
    voter
  )
)

(define-read-only (is-proposal-approved (proposal-id uint))
  (if (is-proposal-canceled proposal-id)
    false
    (let ((proposal (unwrap! (get-proposal proposal-id) false)))
      (> (get votes-for proposal) (get votes-against proposal))
    )
  )
)

(define-read-only (is-proposal-active (proposal-id uint))
  (let ((proposal (unwrap! (get-proposal proposal-id) false)))
    (< (- stacks-block-height (get created-at proposal)) (var-get voting-period))
  )
)

(define-public (register-student)
  (begin
    (asserts! (not (get-student tx-sender)) ERR_ALREADY_REGISTERED)
    (map-set students tx-sender true)
    (ok true)
  )
)

(define-public (deposit-funds)
  (let ((amount (stx-get-balance tx-sender)))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-funds (+ (var-get total-funds) amount))
    (ok amount)
  )
)

(define-public (propose-scholarship (recipient principal) (amount uint) (description (string-ascii 256)))
  (let ((proposal-id (+ (var-get proposal-counter) u1)))
    (asserts! (get-student tx-sender) ERR_NOT_REGISTERED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (var-get total-funds)) ERR_INSUFFICIENT_FUNDS)
    
    (map-set proposals proposal-id
      {
        recipient: recipient,
        amount: amount,
        description: description,
        proposer: tx-sender,
        votes-for: u0,
        votes-against: u0,
        created-at: stacks-block-height,
        executed: false
      }
    )
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-proposal (proposal-id uint) (vote bool))
  (let ((proposal (unwrap! (get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (asserts! (get-student tx-sender) ERR_NOT_REGISTERED)
    (asserts! (is-none (get-student-vote proposal-id tx-sender)) ERR_ALREADY_VOTED)
    (asserts! (is-proposal-active proposal-id) ERR_PROPOSAL_EXPIRED)
    
    (map-set student-votes
      {proposal-id: proposal-id, voter: tx-sender}
      {vote: vote, voted-at: stacks-block-height}
    )
    
    (if vote
      (map-set proposals proposal-id
        (merge proposal {votes-for: (+ (get votes-for proposal) u1)})
      )
      (map-set proposals proposal-id
        (merge proposal {votes-against: (+ (get votes-against proposal) u1)})
      )
    )
    
    (ok true)
  )
)

(define-public (delegate-vote (delegate principal))
  (begin
    (asserts! (get-student tx-sender) ERR_NOT_REGISTERED)
    (asserts! (get-student delegate) ERR_DELEGATE_NOT_REGISTERED)
    (asserts! (not (is-eq tx-sender delegate)) ERR_SELF_DELEGATION)
    
    (map-set delegations tx-sender
      {delegate: delegate, delegated-at: stacks-block-height}
    )
    (ok true)
  )
)

(define-public (revoke-delegation)
  (begin
    (asserts! (get-student tx-sender) ERR_NOT_REGISTERED)
    (asserts! (is-some (get-delegation tx-sender)) ERR_UNAUTHORIZED)
    
    (map-delete delegations tx-sender)
    (ok true)
  )
)

(define-public (vote-as-delegate (delegator principal) (proposal-id uint) (vote bool))
  (let ((proposal (unwrap! (get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (delegation (unwrap! (get-delegation delegator) ERR_UNAUTHORIZED)))
    (asserts! (get-student delegator) ERR_NOT_REGISTERED)
    (asserts! (is-eq tx-sender (get delegate delegation)) ERR_UNAUTHORIZED)
    (asserts! (is-none (get-student-vote proposal-id delegator)) ERR_ALREADY_VOTED)
    (asserts! (is-proposal-active proposal-id) ERR_PROPOSAL_EXPIRED)
    
    (map-set student-votes
      {proposal-id: proposal-id, voter: delegator}
      {vote: vote, voted-at: stacks-block-height}
    )
    
    (if vote
      (map-set proposals proposal-id
        (merge proposal {votes-for: (+ (get votes-for proposal) u1)})
      )
      (map-set proposals proposal-id
        (merge proposal {votes-against: (+ (get votes-against proposal) u1)})
      )
    )
    
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let ((proposal (unwrap! (get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (asserts! (not (get executed proposal)) ERR_PROPOSAL_NOT_APPROVED)
    (asserts! (not (is-proposal-canceled proposal-id)) ERR_PROPOSAL_CANCELED)
    (asserts! (not (is-proposal-active proposal-id)) ERR_PROPOSAL_EXPIRED)
    (asserts! (is-proposal-approved proposal-id) ERR_PROPOSAL_NOT_APPROVED)
    (asserts! (>= (var-get total-funds) (get amount proposal)) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))
    
    (map-set proposals proposal-id
      (merge proposal {executed: true})
    )
    
    (var-set total-funds (- (var-get total-funds) (get amount proposal)))
    (ok true)
  )
)

(define-public (cancel-proposal (proposal-id uint))
  (let ((proposal (unwrap! (get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (asserts! (or (is-eq tx-sender (get proposer proposal)) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (not (get executed proposal)) ERR_PROPOSAL_NOT_APPROVED)
    (asserts! (not (is-proposal-canceled proposal-id)) ERR_PROPOSAL_CANCELED)
    (map-set canceled-proposals proposal-id true)
    (ok true)
  )
)

(define-public (emergency-withdraw)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (let ((balance (stx-get-balance (as-contract tx-sender))))
      (try! (as-contract (stx-transfer? balance tx-sender CONTRACT_OWNER)))
      (var-set total-funds u0)
      (ok balance)
    )
  )
)

(define-public (update-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-period u0) ERR_INVALID_AMOUNT)
    (var-set voting-period new-period)
    (ok new-period)
  )
)

(define-public (get-proposal-status (proposal-id uint))
  (let ((proposal (unwrap! (get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (ok {
      active: (is-proposal-active proposal-id),
      approved: (is-proposal-approved proposal-id),
      executed: (get executed proposal),
      canceled: (is-proposal-canceled proposal-id),
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal)
    })
  )
)

(define-read-only (get-contract-info)
  {
    owner: CONTRACT_OWNER,
    total-funds: (var-get total-funds),
    proposal-count: (var-get proposal-counter),
    voting-period: (var-get voting-period),
    contract-balance: (stx-get-balance (as-contract tx-sender)),
    milestone-count: (var-get milestone-counter)
  }
)

(define-public (create-milestone (proposal-id uint) (amount uint) (description (string-ascii 256)))
  (let ((proposal (unwrap! (get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (milestone-id (+ (var-get milestone-counter) u1))
        (current-milestones (default-to {milestone-ids: (list)} (get-proposal-milestones proposal-id)))
        (milestone-list (get milestone-ids current-milestones)))
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (get executed proposal) ERR_PROPOSAL_NOT_APPROVED)
    (asserts! (< (len milestone-list) u10) ERR_INVALID_AMOUNT)
    
    (map-set milestones milestone-id
      {
        proposal-id: proposal-id,
        recipient: (get recipient proposal),
        amount: amount,
        description: description,
        released: false,
        created-at: stacks-block-height
      }
    )
    
    (map-set proposal-milestones proposal-id
      {milestone-ids: (unwrap-panic (as-max-len? (append milestone-list milestone-id) u10))}
    )
    
    (var-set milestone-counter milestone-id)
    (ok milestone-id)
  )
)

(define-public (release-milestone (milestone-id uint))
  (let ((milestone (unwrap! (get-milestone milestone-id) ERR_MILESTONE_NOT_FOUND))
        (proposal (unwrap! (get-proposal (get proposal-id milestone)) ERR_PROPOSAL_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_UNAUTHORIZED)
    (asserts! (not (get released milestone)) ERR_MILESTONE_ALREADY_RELEASED)
    (asserts! (>= (var-get total-funds) (get amount milestone)) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? (get amount milestone) tx-sender (get recipient milestone))))
    
    (map-set milestones milestone-id
      (merge milestone {released: true})
    )
    
    (var-set total-funds (- (var-get total-funds) (get amount milestone)))
    (ok true)
  )
)

(define-public (request-milestone-release (milestone-id uint))
  (let ((milestone (unwrap! (get-milestone milestone-id) ERR_MILESTONE_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get recipient milestone)) ERR_NOT_RECIPIENT)
    (asserts! (not (get released milestone)) ERR_MILESTONE_ALREADY_RELEASED)
    (ok true)
  )
)
