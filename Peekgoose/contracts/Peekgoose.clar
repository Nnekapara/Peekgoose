;; Peekgoose - Disaster Response Coordination Smart Contract
;; A decentralized platform for emergency resource allocation and coordination
;; 
;; Features:
;; - Crowdfunded emergency resource pools
;; - Reputation-based volunteer coordination
;; - Automated resource distribution with multi-signature verification
;; - Transparent fund tracking and accountability
;; - Oracle integration for disaster verification
;; - Time-locked emergency releases
;; - Stakeholder governance for fund allocation

;; =============================================================================
;; CONSTANTS & ERROR CODES
;; =============================================================================

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_DISASTER_NOT_FOUND (err u102))
(define-constant ERR_DISASTER_ALREADY_EXISTS (err u103))
(define-constant ERR_DISASTER_NOT_ACTIVE (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_REQUEST_NOT_FOUND (err u106))
(define-constant ERR_REQUEST_ALREADY_FULFILLED (err u107))
(define-constant ERR_INVALID_VERIFICATION (err u108))
(define-constant ERR_TIMELOCK_NOT_EXPIRED (err u109))
(define-constant ERR_ALREADY_VERIFIED (err u110))
(define-constant ERR_INSUFFICIENT_REPUTATION (err u111))
(define-constant ERR_ALREADY_VOTED (err u112))
(define-constant ERR_INVALID_STATUS (err u113))
(define-constant ERR_WITHDRAWAL_LIMIT_EXCEEDED (err u114))

;; Disaster status constants
(define-constant STATUS_PENDING u0)
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_RESOLVED u2)
(define-constant STATUS_CANCELLED u3)

;; Request status constants
(define-constant REQ_STATUS_PENDING u0)
(define-constant REQ_STATUS_APPROVED u1)
(define-constant REQ_STATUS_FULFILLED u2)
(define-constant REQ_STATUS_REJECTED u3)

;; Minimum values
(define-constant MIN_DONATION u1000000) ;; 1 STX in microSTX
(define-constant MIN_REPUTATION_TO_REQUEST u10)
(define-constant VERIFIER_REPUTATION_REWARD u5)
(define-constant VOLUNTEER_REPUTATION_REWARD u3)

;; Governance thresholds
(define-constant APPROVAL_THRESHOLD u60) ;; 60% approval needed
(define-constant MIN_VERIFIERS u3) ;; Minimum verifiers for approval

;; Timelock period (blocks)
(define-constant EMERGENCY_TIMELOCK u144) ;; ~24 hours at 10 min/block

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

(define-data-var disaster-nonce uint u0)
(define-data-var request-nonce uint u0)
(define-data-var total-funds-raised uint u0)
(define-data-var total-funds-distributed uint u0)
(define-data-var release-nonce uint u0)

;; =============================================================================
;; DATA MAPS
;; =============================================================================

;; Disaster declarations with comprehensive tracking
(define-map disasters
  uint
  {
    creator: principal,
    title: (string-ascii 100),
    location: (string-ascii 100),
    disaster-type: (string-ascii 50),
    severity: uint, ;; 1-5 scale
    status: uint,
    total-raised: uint,
    total-allocated: uint,
    created-at: uint,
    resolved-at: (optional uint),
    verified: bool,
    verification-count: uint
  }
)

;; Resource requests from affected parties or volunteers
(define-map resource-requests
  uint
  {
    disaster-id: uint,
    requester: principal,
    resource-type: (string-ascii 50),
    amount: uint,
    urgency: uint, ;; 1-5 scale
    status: uint,
    created-at: uint,
    fulfilled-at: (optional uint),
    verification-count: uint,
    approvals: uint,
    rejections: uint
  }
)

;; Donor contributions with tracking
(define-map donations
  { disaster-id: uint, donor: principal }
  {
    total-amount: uint,
    donation-count: uint,
    last-donation: uint
  }
)

;; Volunteer/responder reputation system
(define-map reputation-scores
  principal
  {
    score: uint,
    disasters-helped: uint,
    resources-delivered: uint,
    verifications-made: uint,
    last-active: uint
  }
)

;; Verification tracking for disasters
(define-map disaster-verifications
  { disaster-id: uint, verifier: principal }
  bool
)

;; Verification tracking for resource requests
(define-map request-verifications
  { request-id: uint, verifier: principal }
  { approved: bool, voted: bool }
)

;; Oracle addresses authorized to verify disasters
(define-map authorized-oracles
  principal
  bool
)

;; Withdrawal tracking for rate limiting
(define-map withdrawal-tracking
  { disaster-id: uint, recipient: principal }
  {
    total-withdrawn: uint,
    last-withdrawal: uint,
    withdrawal-count: uint
  }
)

;; Emergency fund releases with timelock
(define-map emergency-releases
  uint
  {
    disaster-id: uint,
    amount: uint,
    recipient: principal,
    created-at: uint,
    release-at: uint,
    executed: bool
  }
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

;; Get disaster information
(define-read-only (get-disaster (disaster-id uint))
  (map-get? disasters disaster-id)
)

;; Get resource request information
(define-read-only (get-resource-request (request-id uint))
  (map-get? resource-requests request-id)
)

;; Get donation information for a specific donor and disaster
(define-read-only (get-donation-info (disaster-id uint) (donor principal))
  (map-get? donations { disaster-id: disaster-id, donor: donor })
)

;; Get reputation score for a principal
(define-read-only (get-reputation (user principal))
  (default-to 
    { score: u0, disasters-helped: u0, resources-delivered: u0, verifications-made: u0, last-active: u0 }
    (map-get? reputation-scores user)
  )
)

;; Check if an oracle is authorized
(define-read-only (is-authorized-oracle (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

;; Get total statistics
(define-read-only (get-platform-stats)
  {
    total-disasters: (var-get disaster-nonce),
    total-requests: (var-get request-nonce),
    total-funds-raised: (var-get total-funds-raised),
    total-funds-distributed: (var-get total-funds-distributed)
  }
)

;; Get withdrawal tracking information
(define-read-only (get-withdrawal-info (disaster-id uint) (recipient principal))
  (map-get? withdrawal-tracking { disaster-id: disaster-id, recipient: recipient })
)

;; Get emergency release information
(define-read-only (get-emergency-release (release-id uint))
  (map-get? emergency-releases release-id)
)

;; Calculate available funds for a disaster
(define-read-only (get-available-funds (disaster-id uint))
  (match (map-get? disasters disaster-id)
    disaster (ok (- (get total-raised disaster) (get total-allocated disaster)))
    ERR_DISASTER_NOT_FOUND
  )
)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

;; Update reputation score
(define-private (update-reputation (user principal) (score-delta uint) (activity-type (string-ascii 20)))
  (let
    (
      (current-rep (get-reputation user))
      (current-height stacks-block-height)
    )
    (map-set reputation-scores
      user
      (merge current-rep {
        score: (+ (get score current-rep) score-delta),
        disasters-helped: (if (is-eq activity-type "disaster") 
                            (+ (get disasters-helped current-rep) u1)
                            (get disasters-helped current-rep)),
        resources-delivered: (if (is-eq activity-type "delivery")
                               (+ (get resources-delivered current-rep) u1)
                               (get resources-delivered current-rep)),
        verifications-made: (if (is-eq activity-type "verification")
                              (+ (get verifications-made current-rep) u1)
                              (get verifications-made current-rep)),
        last-active: current-height
      })
    )
  )
)

;; Check if disaster is active
(define-private (is-disaster-active (disaster-id uint))
  (match (map-get? disasters disaster-id)
    disaster (is-eq (get status disaster) STATUS_ACTIVE)
    false
  )
)

;; Calculate approval percentage for a request
(define-private (calculate-approval-rate (request-id uint))
  (match (map-get? resource-requests request-id)
    request 
      (let
        (
          (total-votes (+ (get approvals request) (get rejections request)))
        )
        (if (> total-votes u0)
          (/ (* (get approvals request) u100) total-votes)
          u0
        )
      )
    u0
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - DISASTER MANAGEMENT
;; =============================================================================

;; Declare a new disaster
(define-public (declare-disaster 
  (title (string-ascii 100))
  (location (string-ascii 100))
  (disaster-type (string-ascii 50))
  (severity uint))
  (let
    (
      (disaster-id (var-get disaster-nonce))
      (current-height stacks-block-height)
    )
    ;; Validate severity
    (asserts! (and (>= severity u1) (<= severity u5)) ERR_INVALID_AMOUNT)
    
    ;; Create disaster record
    (map-set disasters
      disaster-id
      {
        creator: tx-sender,
        title: title,
        location: location,
        disaster-type: disaster-type,
        severity: severity,
        status: STATUS_PENDING,
        total-raised: u0,
        total-allocated: u0,
        created-at: current-height,
        resolved-at: none,
        verified: false,
        verification-count: u0
      }
    )
    
    ;; Increment nonce
    (var-set disaster-nonce (+ disaster-id u1))
    
    ;; Update reputation
    (update-reputation tx-sender u1 "disaster")
    
    (ok disaster-id)
  )
)

;; Verify a disaster (by authorized oracle or community)
(define-public (verify-disaster (disaster-id uint))
  (let
    (
      (disaster (unwrap! (map-get? disasters disaster-id) ERR_DISASTER_NOT_FOUND))
      (already-verified (default-to false 
        (map-get? disaster-verifications { disaster-id: disaster-id, verifier: tx-sender })))
    )
    ;; Check if already verified by this verifier
    (asserts! (not already-verified) ERR_ALREADY_VERIFIED)
    
    ;; Check authorization (either oracle or high reputation)
    (asserts! (or 
      (is-authorized-oracle tx-sender)
      (>= (get score (get-reputation tx-sender)) u50)
    ) ERR_UNAUTHORIZED)
    
    ;; Record verification
    (map-set disaster-verifications
      { disaster-id: disaster-id, verifier: tx-sender }
      true
    )
    
    ;; Update disaster
    (let
      (
        (new-verification-count (+ (get verification-count disaster) u1))
        (is-now-verified (>= new-verification-count MIN_VERIFIERS))
      )
      (map-set disasters
        disaster-id
        (merge disaster {
          verification-count: new-verification-count,
          verified: is-now-verified,
          status: (if is-now-verified STATUS_ACTIVE (get status disaster))
        })
      )
      
      ;; Reward verifier
      (update-reputation tx-sender VERIFIER_REPUTATION_REWARD "verification")
      
      (ok is-now-verified)
    )
  )
)

;; Donate to a disaster relief fund
(define-public (donate-to-disaster (disaster-id uint) (amount uint))
  (let
    (
      (disaster (unwrap! (map-get? disasters disaster-id) ERR_DISASTER_NOT_FOUND))
      (current-donation (default-to 
        { total-amount: u0, donation-count: u0, last-donation: u0 }
        (map-get? donations { disaster-id: disaster-id, donor: tx-sender })))
      (current-height stacks-block-height)
    )
    ;; Validate amount
    (asserts! (>= amount MIN_DONATION) ERR_INVALID_AMOUNT)
    
    ;; Check disaster is active
    (asserts! (is-disaster-active disaster-id) ERR_DISASTER_NOT_ACTIVE)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update disaster total
    (map-set disasters
      disaster-id
      (merge disaster {
        total-raised: (+ (get total-raised disaster) amount)
      })
    )
    
    ;; Update donation record
    (map-set donations
      { disaster-id: disaster-id, donor: tx-sender }
      {
        total-amount: (+ (get total-amount current-donation) amount),
        donation-count: (+ (get donation-count current-donation) u1),
        last-donation: current-height
      }
    )
    
    ;; Update global stats
    (var-set total-funds-raised (+ (var-get total-funds-raised) amount))
    
    ;; Reward donor with reputation
    (update-reputation tx-sender (/ amount u1000000) "disaster")
    
    (ok amount)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - RESOURCE REQUEST MANAGEMENT
;; =============================================================================

;; Create a resource request
(define-public (create-resource-request
  (disaster-id uint)
  (resource-type (string-ascii 50))
  (amount uint)
  (urgency uint))
  (let
    (
      (request-id (var-get request-nonce))
      (requester-rep (get-reputation tx-sender))
      (current-height stacks-block-height)
    )
    ;; Validate disaster exists and is active
    (asserts! (is-disaster-active disaster-id) ERR_DISASTER_NOT_ACTIVE)
    
    ;; Validate amount
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    ;; Validate urgency
    (asserts! (and (>= urgency u1) (<= urgency u5)) ERR_INVALID_AMOUNT)
    
    ;; Check minimum reputation
    (asserts! (>= (get score requester-rep) MIN_REPUTATION_TO_REQUEST) ERR_INSUFFICIENT_REPUTATION)
    
    ;; Create request
    (map-set resource-requests
      request-id
      {
        disaster-id: disaster-id,
        requester: tx-sender,
        resource-type: resource-type,
        amount: amount,
        urgency: urgency,
        status: REQ_STATUS_PENDING,
        created-at: current-height,
        fulfilled-at: none,
        verification-count: u0,
        approvals: u0,
        rejections: u0
      }
    )
    
    ;; Increment nonce
    (var-set request-nonce (+ request-id u1))
    
    (ok request-id)
  )
)

;; Vote on a resource request
(define-public (vote-on-request (request-id uint) (approve bool))
  (let
    (
      (request (unwrap! (map-get? resource-requests request-id) ERR_REQUEST_NOT_FOUND))
      (voter-rep (get-reputation tx-sender))
      (already-voted (default-to 
        { approved: false, voted: false }
        (map-get? request-verifications { request-id: request-id, verifier: tx-sender })))
    )
    ;; Check if already voted
    (asserts! (not (get voted already-voted)) ERR_ALREADY_VOTED)
    
    ;; Check reputation requirement
    (asserts! (>= (get score voter-rep) u20) ERR_INSUFFICIENT_REPUTATION)
    
    ;; Check request is pending
    (asserts! (is-eq (get status request) REQ_STATUS_PENDING) ERR_INVALID_STATUS)
    
    ;; Record vote
    (map-set request-verifications
      { request-id: request-id, verifier: tx-sender }
      { approved: approve, voted: true }
    )
    
    ;; Update request
    (map-set resource-requests
      request-id
      (merge request {
        verification-count: (+ (get verification-count request) u1),
        approvals: (if approve (+ (get approvals request) u1) (get approvals request)),
        rejections: (if approve (get rejections request) (+ (get rejections request) u1))
      })
    )
    
    ;; Reward voter
    (update-reputation tx-sender u1 "verification")
    
    (ok true)
  )
)

;; Approve and allocate resources (by high-reputation members or auto-approve if threshold met)
(define-public (approve-and-allocate (request-id uint))
  (let
    (
      (request (unwrap! (map-get? resource-requests request-id) ERR_REQUEST_NOT_FOUND))
      (disaster (unwrap! (map-get? disasters (get disaster-id request)) ERR_DISASTER_NOT_FOUND))
      (available-funds (- (get total-raised disaster) (get total-allocated disaster)))
      (approval-rate (calculate-approval-rate request-id))
      (current-height stacks-block-height)
    )
    ;; Check request is pending
    (asserts! (is-eq (get status request) REQ_STATUS_PENDING) ERR_INVALID_STATUS)
    
    ;; Check minimum verifications
    (asserts! (>= (get verification-count request) MIN_VERIFIERS) ERR_INVALID_VERIFICATION)
    
    ;; Check approval threshold
    (asserts! (>= approval-rate APPROVAL_THRESHOLD) ERR_INVALID_VERIFICATION)
    
    ;; Check sufficient funds
    (asserts! (>= available-funds (get amount request)) ERR_INSUFFICIENT_FUNDS)
    
    ;; Update disaster allocation
    (map-set disasters
      (get disaster-id request)
      (merge disaster {
        total-allocated: (+ (get total-allocated disaster) (get amount request))
      })
    )
    
    ;; Transfer funds to requester
    (try! (as-contract (stx-transfer? (get amount request) tx-sender (get requester request))))
    
    ;; Update request status
    (map-set resource-requests
      request-id
      (merge request {
        status: REQ_STATUS_FULFILLED,
        fulfilled-at: (some current-height)
      })
    )
    
    ;; Update global stats
    (var-set total-funds-distributed (+ (var-get total-funds-distributed) (get amount request)))
    
    ;; Update requester reputation
    (update-reputation (get requester request) VOLUNTEER_REPUTATION_REWARD "delivery")
    
    (ok (get amount request))
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - EMERGENCY OPERATIONS
;; =============================================================================

;; Create emergency release with timelock
(define-public (create-emergency-release
  (disaster-id uint)
  (amount uint)
  (recipient principal))
  (let
    (
      (release-id (var-get release-nonce))
      (disaster (unwrap! (map-get? disasters disaster-id) ERR_DISASTER_NOT_FOUND))
      (available-funds (- (get total-raised disaster) (get total-allocated disaster)))
      (requester-rep (get-reputation tx-sender))
      (current-height stacks-block-height)
    )
    ;; Validate disaster is active
    (asserts! (is-disaster-active disaster-id) ERR_DISASTER_NOT_ACTIVE)
    
    ;; Check high reputation or authorized oracle
    (asserts! (or 
      (>= (get score requester-rep) u100)
      (is-authorized-oracle tx-sender)
    ) ERR_INSUFFICIENT_REPUTATION)
    
    ;; Check sufficient funds
    (asserts! (>= available-funds amount) ERR_INSUFFICIENT_FUNDS)
    
    ;; Create emergency release
    (map-set emergency-releases
      release-id
      {
        disaster-id: disaster-id,
        amount: amount,
        recipient: recipient,
        created-at: current-height,
        release-at: (+ current-height EMERGENCY_TIMELOCK),
        executed: false
      }
    )
    
    ;; Reserve funds
    (map-set disasters
      disaster-id
      (merge disaster {
        total-allocated: (+ (get total-allocated disaster) amount)
      })
    )
    
    ;; Increment nonce
    (var-set release-nonce (+ release-id u1))
    
    (ok release-id)
  )
)

;; Execute emergency release after timelock
(define-public (execute-emergency-release (release-id uint))
  (let
    (
      (release (unwrap! (map-get? emergency-releases release-id) ERR_REQUEST_NOT_FOUND))
      (current-height stacks-block-height)
    )
    ;; Check not already executed
    (asserts! (not (get executed release)) ERR_REQUEST_ALREADY_FULFILLED)
    
    ;; Check timelock expired
    (asserts! (>= current-height (get release-at release)) ERR_TIMELOCK_NOT_EXPIRED)
    
    ;; Transfer funds
    (try! (as-contract (stx-transfer? (get amount release) tx-sender (get recipient release))))
    
    ;; Mark as executed
    (map-set emergency-releases
      release-id
      (merge release { executed: true })
    )
    
    ;; Update global stats
    (var-set total-funds-distributed (+ (var-get total-funds-distributed) (get amount release)))
    
    (ok (get amount release))
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - GOVERNANCE & ADMIN
;; =============================================================================

;; Add authorized oracle (owner only)
(define-public (add-authorized-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-oracles oracle true)
    (ok true)
  )
)

;; Remove authorized oracle (owner only)
(define-public (remove-authorized-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-oracles oracle false)
    (ok true)
  )
)

;; Resolve disaster (by creator or high-reputation member)
(define-public (resolve-disaster (disaster-id uint))
  (let
    (
      (disaster (unwrap! (map-get? disasters disaster-id) ERR_DISASTER_NOT_FOUND))
      (caller-rep (get-reputation tx-sender))
      (current-height stacks-block-height)
    )
    ;; Check authorization
    (asserts! (or 
      (is-eq tx-sender (get creator disaster))
      (>= (get score caller-rep) u100)
      (is-eq tx-sender CONTRACT_OWNER)
    ) ERR_UNAUTHORIZED)
    
    ;; Check disaster is active
    (asserts! (is-eq (get status disaster) STATUS_ACTIVE) ERR_INVALID_STATUS)
    
    ;; Update status
    (map-set disasters
      disaster-id
      (merge disaster {
        status: STATUS_RESOLVED,
        resolved-at: (some current-height)
      })
    )
    
    (ok true)
  )
)

;; Withdraw remaining funds (after disaster resolved, with limits)
(define-public (withdraw-remaining-funds (disaster-id uint))
  (let
    (
      (disaster (unwrap! (map-get? disasters disaster-id) ERR_DISASTER_NOT_FOUND))
      (remaining-funds (- (get total-raised disaster) (get total-allocated disaster)))
      (withdrawal-info (default-to
        { total-withdrawn: u0, last-withdrawal: u0, withdrawal-count: u0 }
        (map-get? withdrawal-tracking { disaster-id: disaster-id, recipient: tx-sender })))
      (current-height stacks-block-height)
    )
    ;; Check disaster is resolved
    (asserts! (is-eq (get status disaster) STATUS_RESOLVED) ERR_INVALID_STATUS)
    
    ;; Check authorization
    (asserts! (is-eq tx-sender (get creator disaster)) ERR_UNAUTHORIZED)
    
    ;; Check sufficient funds
    (asserts! (> remaining-funds u0) ERR_INSUFFICIENT_FUNDS)
    
    ;; Transfer remaining funds
    (try! (as-contract (stx-transfer? remaining-funds tx-sender (get creator disaster))))
    
    ;; Update disaster
    (map-set disasters
      disaster-id
      (merge disaster {
        total-allocated: (get total-raised disaster)
      })
    )
    
    ;; Track withdrawal
    (map-set withdrawal-tracking
      { disaster-id: disaster-id, recipient: tx-sender }
      {
        total-withdrawn: (+ (get total-withdrawn withdrawal-info) remaining-funds),
        last-withdrawal: current-height,
        withdrawal-count: (+ (get withdrawal-count withdrawal-info) u1)
      }
    )
    
    (ok remaining-funds)
  )
)

;; =============================================================================
;; INITIALIZATION
;; =============================================================================

;; Initialize contract owner as first oracle
(map-set authorized-oracles CONTRACT_OWNER true)