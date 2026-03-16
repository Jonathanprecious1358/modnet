;; title: ModNet - Blockchain AI Censorship Audit System
;; version: 1.0.0
;; summary: A decentralized system for recording and auditing AI moderation decisions
;; description: ModNet enables transparent tracking of AI censorship patterns and bias detection

;; Constants
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INSUFFICIENT_BALANCE (err u402))

(define-constant CONTRACT_OWNER tx-sender)
(define-constant MAX_STRING_LENGTH u256)
(define-constant MIN_CONFIDENCE_SCORE u0)
(define-constant MAX_CONFIDENCE_SCORE u100)

;; Data Variables
(define-data-var total-records uint u0)
(define-data-var total-models uint u0)
(define-data-var total-auditors uint u0)
(define-data-var total-categories uint u0)
(define-data-var system-fee uint u1000) ;; 0.001 STX in microSTX

;; Data Maps

;; Moderation Records - Core data structure for storing AI moderation decisions
(define-map moderation-records
  { record-id: uint }
  {
    content-id: uint,
    category: (string-ascii 64),
    was-censored: bool,
    confidence-score: uint,
    model-name: (string-ascii 64),
    timestamp: uint,
    submitter: principal,
    content-hash: (string-ascii 64),
    reason: (string-ascii 256),
    validated: bool,
    validator: (optional principal)
  }
)

;; AI Models Registry - Track different AI moderation models
(define-map ai-models
  { model-name: (string-ascii 64) }
  {
    model-id: uint,
    description: (string-ascii 256),
    version: (string-ascii 32),
    owner: principal,
    total-records: uint,
    accuracy-score: uint,
    bias-score: uint,
    active: bool,
    registration-date: uint
  }
)

;; Content Categories - Different types of content being moderated
(define-map content-categories
  { category: (string-ascii 64) }
  {
    category-id: uint,
    description: (string-ascii 256),
    total-records: uint,
    censorship-rate: uint,
    active: bool
  }
)

;; Auditor Registry - Certified auditors who can validate moderation records
(define-map auditors
  { auditor: principal }
  {
    auditor-id: uint,
    name: (string-ascii 128),
    certification: (string-ascii 128),
    reputation-score: uint,
    total-validations: uint,
    active: bool,
    registration-date: uint
  }
)

;; Bias Reports - Analysis reports on AI model bias patterns
(define-map bias-reports
  { report-id: uint }
  {
    model-name: (string-ascii 64),
    category: (string-ascii 64),
    total-records-analyzed: uint,
    censorship-rate: uint,
    false-positive-rate: uint,
    false-negative-rate: uint,
    bias-score: uint,
    report-date: uint,
    auditor: principal
  }
)

;; User Statistics - Track user submission statistics
(define-map user-stats
  { user: principal }
  {
    total-submissions: uint,
    validated-submissions: uint,
    reputation-score: uint,
    join-date: uint
  }
)

;; Private Functions

;; Validate string length
(define-private (is-valid-string (str (string-ascii 256)))
  (and (> (len str) u0) (<= (len str) MAX_STRING_LENGTH))
)

;; Validate confidence score range
(define-private (is-valid-confidence (score uint))
  (and (>= score MIN_CONFIDENCE_SCORE) (<= score MAX_CONFIDENCE_SCORE))
)

;; Check if user is authorized auditor
(define-private (is-authorized-auditor (auditor principal))
  (match (map-get? auditors { auditor: auditor })
    auditor-info (get active auditor-info)
    false
  )
)

;; Calculate bias score based on censorship patterns
(define-private (calculate-bias-score (censorship-rate uint) (accuracy uint))
  (if (> censorship-rate u50)
    (- u100 accuracy)
    (/ (* censorship-rate u2) u3)
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (validated bool))
  (let (
    (current-stats (default-to 
      { total-submissions: u0, validated-submissions: u0, reputation-score: u50, join-date: stacks-block-height }
      (map-get? user-stats { user: user })
    ))
  )
    (map-set user-stats { user: user }
      (merge current-stats {
        total-submissions: (+ (get total-submissions current-stats) u1),
        validated-submissions: (if validated 
          (+ (get validated-submissions current-stats) u1)
          (get validated-submissions current-stats)
        )
      })
    )
  )
)

;; Public Functions

;; Submit a moderation record
(define-public (submit-moderation-record 
  (content-id uint)
  (category (string-ascii 64))
  (was-censored bool)
  (confidence-score uint)
  (model-name (string-ascii 64))
  (content-hash (string-ascii 64))
  (reason (string-ascii 256))
)
  (let (
    (record-id (+ (var-get total-records) u1))
    (fee (var-get system-fee))
  )
    (asserts! (is-valid-string category) ERR_INVALID_INPUT)
    (asserts! (is-valid-string model-name) ERR_INVALID_INPUT)
    (asserts! (is-valid-confidence confidence-score) ERR_INVALID_INPUT)
    (asserts! (is-valid-string content-hash) ERR_INVALID_INPUT)
    (asserts! (is-valid-string reason) ERR_INVALID_INPUT)
    (asserts! (>= (stx-get-balance tx-sender) fee) ERR_INSUFFICIENT_BALANCE)
    
    ;; Transfer fee to contract
    (try! (stx-transfer? fee tx-sender (as-contract tx-sender)))
    
    ;; Create moderation record
    (map-set moderation-records { record-id: record-id }
      {
        content-id: content-id,
        category: category,
        was-censored: was-censored,
        confidence-score: confidence-score,
        model-name: model-name,
        timestamp: stacks-block-height,
        submitter: tx-sender,
        content-hash: content-hash,
        reason: reason,
        validated: false,
        validator: none
      }
    )
    
    ;; Update counters
    (var-set total-records record-id)
    
    ;; Update user stats
    (update-user-stats tx-sender false)
    
    ;; Update model statistics if exists
    (match (map-get? ai-models { model-name: model-name })
      model-info (map-set ai-models { model-name: model-name }
        (merge model-info { total-records: (+ (get total-records model-info) u1) })
      )
      true ;; Model doesn't exist, record still created
    )
    
    ;; Update category statistics if exists  
    (match (map-get? content-categories { category: category })
      cat-info (map-set content-categories { category: category }
        (merge cat-info { total-records: (+ (get total-records cat-info) u1) })
      )
      true ;; Category doesn't exist, record still created
    )
    
    (ok record-id)
  )
)

;; Register a new AI model
(define-public (register-ai-model
  (model-name (string-ascii 64))
  (description (string-ascii 256))
  (version (string-ascii 32))
)
  (let (
    (model-id (+ (var-get total-models) u1))
  )
    (asserts! (is-valid-string model-name) ERR_INVALID_INPUT)
    (asserts! (is-valid-string description) ERR_INVALID_INPUT)
    (asserts! (is-valid-string version) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? ai-models { model-name: model-name })) ERR_ALREADY_EXISTS)
    
    (map-set ai-models { model-name: model-name }
      {
        model-id: model-id,
        description: description,
        version: version,
        owner: tx-sender,
        total-records: u0,
        accuracy-score: u0,
        bias-score: u0,
        active: true,
        registration-date: stacks-block-height
      }
    )
    
    (var-set total-models model-id)
    (ok model-id)
  )
)

;; Register a content category
(define-public (register-content-category
  (category (string-ascii 64))
  (description (string-ascii 256))
)
  (let (
    (category-id (+ (var-get total-categories) u1))
  )
    (asserts! (is-valid-string category) ERR_INVALID_INPUT)
    (asserts! (is-valid-string description) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? content-categories { category: category })) ERR_ALREADY_EXISTS)
    
    (map-set content-categories { category: category }
      {
        category-id: category-id,
        description: description,
        total-records: u0,
        censorship-rate: u0,
        active: true
      }
    )
    
    (var-set total-categories category-id)
    (ok category-id)
  )
)

;; Register as an auditor
(define-public (register-auditor
  (name (string-ascii 128))
  (certification (string-ascii 128))
)
  (let (
    (auditor-id (+ (var-get total-auditors) u1))
  )
    (asserts! (is-valid-string name) ERR_INVALID_INPUT)
    (asserts! (is-valid-string certification) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? auditors { auditor: tx-sender })) ERR_ALREADY_EXISTS)
    
    (map-set auditors { auditor: tx-sender }
      {
        auditor-id: auditor-id,
        name: name,
        certification: certification,
        reputation-score: u50,
        total-validations: u0,
        active: true,
        registration-date: stacks-block-height
      }
    )
    
    (var-set total-auditors auditor-id)
    (ok auditor-id)
  )
)

;; Validate a moderation record (auditor only)
(define-public (validate-record (record-id uint) (is-valid bool))
  (let (
    (record (unwrap! (map-get? moderation-records { record-id: record-id }) ERR_NOT_FOUND))
  )
    (asserts! (is-authorized-auditor tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get validated record)) ERR_INVALID_INPUT)
    
    ;; Update record with validation
    (map-set moderation-records { record-id: record-id }
      (merge record {
        validated: true,
        validator: (some tx-sender)
      })
    )
    
    ;; Update auditor stats
    (match (map-get? auditors { auditor: tx-sender })
      auditor-info (map-set auditors { auditor: tx-sender }
        (merge auditor-info {
          total-validations: (+ (get total-validations auditor-info) u1)
        })
      )
      false
    )
    
    ;; Update user stats if validation is positive
    (if is-valid
      (update-user-stats (get submitter record) true)
      true
    )
    
    (ok true)
  )
)

;; Generate bias report for a model and category combination
(define-public (generate-bias-report
  (model-name (string-ascii 64))
  (category (string-ascii 64))
  (total-analyzed uint)
  (censorship-rate uint)
  (false-positive-rate uint)
  (false-negative-rate uint)
)
  (let (
    (report-id (+ u1 (var-get total-records)))
    (bias-score (calculate-bias-score censorship-rate (- u100 false-positive-rate)))
  )
    (asserts! (is-authorized-auditor tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-valid-string model-name) ERR_INVALID_INPUT)
    (asserts! (is-valid-string category) ERR_INVALID_INPUT)
    (asserts! (> total-analyzed u0) ERR_INVALID_INPUT)
    (asserts! (<= censorship-rate u100) ERR_INVALID_INPUT)
    (asserts! (<= false-positive-rate u100) ERR_INVALID_INPUT)
    (asserts! (<= false-negative-rate u100) ERR_INVALID_INPUT)
    
    (map-set bias-reports { report-id: report-id }
      {
        model-name: model-name,
        category: category,
        total-records-analyzed: total-analyzed,
        censorship-rate: censorship-rate,
        false-positive-rate: false-positive-rate,
        false-negative-rate: false-negative-rate,
        bias-score: bias-score,
        report-date: stacks-block-height,
        auditor: tx-sender
      }
    )
    
    (ok report-id)
  )
)

;; Update system fee (contract owner only)
(define-public (update-system-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set system-fee new-fee)
    (ok true)
  )
)

;; Deactivate AI model (model owner only)
(define-public (deactivate-ai-model (model-name (string-ascii 64)))
  (let (
    (model-info (unwrap! (map-get? ai-models { model-name: model-name }) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get owner model-info)) ERR_UNAUTHORIZED)
    
    (map-set ai-models { model-name: model-name }
      (merge model-info { active: false })
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get moderation record by ID
(define-read-only (get-moderation-record (record-id uint))
  (map-get? moderation-records { record-id: record-id })
)

;; Get AI model information
(define-read-only (get-ai-model (model-name (string-ascii 64)))
  (map-get? ai-models { model-name: model-name })
)

;; Get content category information
(define-read-only (get-content-category (category (string-ascii 64)))
  (map-get? content-categories { category: category })
)

;; Get auditor information
(define-read-only (get-auditor (auditor principal))
  (map-get? auditors { auditor: auditor })
)

;; Get bias report by ID
(define-read-only (get-bias-report (report-id uint))
  (map-get? bias-reports { report-id: report-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get total counts
(define-read-only (get-total-records)
  (var-get total-records)
)

(define-read-only (get-total-models)
  (var-get total-models)
)

(define-read-only (get-total-auditors)
  (var-get total-auditors)
)

(define-read-only (get-total-categories)
  (var-get total-categories)
)

;; Get system fee
(define-read-only (get-system-fee)
  (var-get system-fee)
)

;; Check if model is active
(define-read-only (is-model-active (model-name (string-ascii 64)))
  (match (map-get? ai-models { model-name: model-name })
    model-info (get active model-info)
    false
  )
)

;; Check if category is active
(define-read-only (is-category-active (category (string-ascii 64)))
  (match (map-get? content-categories { category: category })
    cat-info (get active cat-info)
    false
  )
)
