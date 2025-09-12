;; Manufacturing Verification and Quality Control Smart Contract
;; Comprehensive quality assurance system for pharmaceutical manufacturing, including GMP compliance,
;; batch verification, quality testing, equipment validation, and regulatory audit trails.

;; ========== CONSTANTS ==========

;; Error constants for comprehensive error handling
(define-constant ERR-UNAUTHORIZED (err u600))
(define-constant ERR-MANUFACTURER-NOT-FOUND (err u601))
(define-constant ERR-BATCH-NOT-FOUND (err u602))
(define-constant ERR-INVALID-TEST-RESULT (err u603))
(define-constant ERR-EQUIPMENT-NOT-VALIDATED (err u604))
(define-constant ERR-GMP-VIOLATION (err u605))
(define-constant ERR-INSUFFICIENT-TESTS (err u606))
(define-constant ERR-CONTRACT-PAUSED (err u607))
(define-constant ERR-INVALID-CERTIFICATION (err u608))
(define-constant ERR-BATCH-ALREADY-CERTIFIED (err u609))
(define-constant ERR-AUDIT-IN-PROGRESS (err u610))
(define-constant ERR-INVALID-PARAMETERS (err u611))

;; Quality test types
(define-constant TEST-TYPE-PURITY u1)
(define-constant TEST-TYPE-POTENCY u2)
(define-constant TEST-TYPE-STABILITY u3)
(define-constant TEST-TYPE-CONTAMINATION u4)
(define-constant TEST-TYPE-DISSOLUTION u5)
(define-constant TEST-TYPE-STERILITY u6)
(define-constant TEST-TYPE-ENDOTOXIN u7)
(define-constant TEST-TYPE-PARTICULATE u8)

;; GMP compliance levels
(define-constant GMP-COMPLIANT u1)
(define-constant GMP-WARNING u2)
(define-constant GMP-NON-COMPLIANT u3)
(define-constant GMP-CRITICAL u4)

;; Equipment validation status
(define-constant VALIDATION-PENDING u1)
(define-constant VALIDATION-VALID u2)
(define-constant VALIDATION-EXPIRED u3)
(define-constant VALIDATION-FAILED u4)

;; Certification levels
(define-constant CERT-LEVEL-BASIC u1)
(define-constant CERT-LEVEL-STANDARD u2)
(define-constant CERT-LEVEL-PREMIUM u3)
(define-constant CERT-LEVEL-PHARMA-GRADE u4)

;; Quality thresholds (percentages * 100 for precision)
(define-constant MIN-PURITY-THRESHOLD u9500)      ;; 95.00%
(define-constant MIN-POTENCY-THRESHOLD u9000)     ;; 90.00%
(define-constant MAX-CONTAMINATION-THRESHOLD u100) ;; 1.00%
(define-constant MIN-STABILITY-THRESHOLD u8500)   ;; 85.00%

;; Maximum values for validation
(define-constant MAX-MANUFACTURERS u500)
(define-constant MAX-EQUIPMENT-PER-FACILITY u100)
(define-constant MAX-TESTS_PER_BATCH u50)
(define-constant MAX-AUDIT_DURATION u720) ;; Maximum audit duration in blocks (~30 days)

;; ========== DATA VARIABLES ==========

;; Contract administration
(define-data-var contract-owner principal tx-sender)
(define-data-var regulatory-authority principal tx-sender)
(define-data-var contract-paused bool false)

;; Global counters for unique ID generation
(define-data-var manufacturer-counter uint u0)
(define-data-var batch-counter uint u0)
(define-data-var test-counter uint u0)
(define-data-var equipment-counter uint u0)
(define-data-var audit-counter uint u0)
(define-data-var certification-counter uint u0)

;; Platform statistics
(define-data-var total-manufacturers uint u0)
(define-data-var total-certified-batches uint u0)
(define-data-var total-quality-tests uint u0)
(define-data-var total-equipment-validated uint u0)
(define-data-var total-audits-completed uint u0)

;; Quality assurance metrics
(define-data-var average-batch-quality-score uint u0)
(define-data-var total-gmp-violations uint u0)
(define-data-var platform-certification-rate uint u0)

;; ========== DATA MAPS ==========

;; Registered pharmaceutical manufacturers
(define-map registered-manufacturers
  { manufacturer-id: uint }
  {
    owner: principal,
    company-name: (string-ascii 64),
    license-number: (string-ascii 32),
    gmp-certification-level: uint,
    registration-date: uint,
    last-audit-date: uint,
    compliance-score: uint, ;; 0-10000 scale (0.00-100.00%)
    is-active: bool,
    facility-location: (string-ascii 128),
    contact-info: (string-ascii 64),
    certifications: (list 10 (string-ascii 32))
  }
)

;; Manufacturing batch records
(define-map manufacturing-batches
  { batch-id: uint }
  {
    manufacturer-id: uint,
    batch-number: (string-ascii 32),
    product-name: (string-ascii 64),
    api-ingredient: (string-ascii 32), ;; Active Pharmaceutical Ingredient
    manufacturing-date: uint,
    expiration-date: uint,
    batch-size: uint,
    formula-version: (string-ascii 16),
    production-line: (string-ascii 16),
    quality-verified: bool,
    certification-level: uint,
    overall-quality-score: uint, ;; 0-10000 scale
    gmp-compliant: bool,
    release-approved: bool
  }
)

;; Quality testing records
(define-map quality-tests
  { test-id: uint }
  {
    batch-id: uint,
    test-type: uint,
    test-date: uint,
    tested-by: principal,
    test-method: (string-ascii 32),
    test-result: uint, ;; Result value (scaled appropriately)
    pass-threshold: uint,
    test-passed: bool,
    notes: (string-ascii 256),
    equipment-used: uint, ;; Reference to equipment ID
    certified-by: principal,
    verification-hash: (string-ascii 64)
  }
)

;; Equipment validation and calibration
(define-map manufacturing-equipment
  { equipment-id: uint }
  {
    manufacturer-id: uint,
    equipment-name: (string-ascii 64),
    equipment-type: (string-ascii 32),
    serial-number: (string-ascii 32),
    installation-date: uint,
    last-calibration-date: uint,
    next-calibration-due: uint,
    validation-status: uint,
    calibration-certificate: (string-ascii 64), ;; Hash of certificate
    maintenance-history: (list 20 uint), ;; List of maintenance dates
    operational: bool
  }
)

;; GMP compliance tracking
(define-map gmp-compliance-records
  { manufacturer-id: uint, compliance-date: uint }
  {
    compliance-officer: principal,
    gmp-level: uint,
    violations-found: uint,
    corrective-actions: (list 10 (string-ascii 128)),
    compliance-notes: (string-ascii 512),
    next-review-date: uint,
    certificate-issued: bool,
    certificate-hash: (string-ascii 64)
  }
)

;; Regulatory audit records
(define-map regulatory-audits
  { audit-id: uint }
  {
    manufacturer-id: uint,
    auditor: principal,
    audit-start-date: uint,
    audit-end-date: uint,
    audit-type: (string-ascii 32), ;; "routine", "complaint", "inspection"
    findings: (list 20 (string-ascii 256)),
    violations-count: uint,
    compliance-rating: uint, ;; 0-10000 scale
    corrective-action-required: bool,
    followup-required: bool,
    audit-report-hash: (string-ascii 64),
    status: (string-ascii 16) ;; "ongoing", "completed", "followup"
  }
)

;; Batch certifications
(define-map batch-certifications
  { certification-id: uint }
  {
    batch-id: uint,
    certification-level: uint,
    certified-by: principal,
    certification-date: uint,
    expiration-date: uint,
    tests-passed: uint,
    total-tests: uint,
    quality-score: uint,
    certificate-hash: (string-ascii 64),
    valid: bool
  }
)

;; Principal-to-manufacturer mapping
(define-map manufacturer-by-principal
  { owner: principal }
  { manufacturer-id: uint }
)

;; ========== PRIVATE FUNCTIONS ==========

;; Validate test type
(define-private (is-valid-test-type (test-type uint))
  (and (>= test-type TEST-TYPE-PURITY) (<= test-type TEST-TYPE-PARTICULATE))
)

;; Validate GMP compliance level
(define-private (is-valid-gmp-level (level uint))
  (and (>= level GMP-COMPLIANT) (<= level GMP-CRITICAL))
)

;; Validate certification level
(define-private (is-valid-cert-level (level uint))
  (and (>= level CERT-LEVEL-BASIC) (<= level CERT-LEVEL-PHARMA-GRADE))
)

;; Check if contract is active
(define-private (is-contract-active)
  (not (var-get contract-paused))
)

;; Check contract owner privileges
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Check regulatory authority privileges
(define-private (is-regulatory-authority)
  (is-eq tx-sender (var-get regulatory-authority))
)

;; Calculate quality score based on test results
(define-private (calculate-quality-score (purity uint) (potency uint) (contamination uint))
  (let ((purity-score (if (>= purity MIN-PURITY-THRESHOLD) u3000 u0))
        (potency-score (if (>= potency MIN-POTENCY-THRESHOLD) u3000 u0))
        (contamination-score (if (<= contamination MAX-CONTAMINATION-THRESHOLD) u4000 u0)))
    (+ purity-score potency-score contamination-score)
  )
)

;; Validate test result against threshold
(define-private (validate-test-result (test-type uint) (result uint))
  (if (is-eq test-type TEST-TYPE-PURITY)
    (>= result MIN-PURITY-THRESHOLD)
    (if (is-eq test-type TEST-TYPE-POTENCY)
      (>= result MIN-POTENCY-THRESHOLD)
      (if (is-eq test-type TEST-TYPE-CONTAMINATION)
        (<= result MAX-CONTAMINATION-THRESHOLD)
        (if (is-eq test-type TEST-TYPE-STABILITY)
          (>= result MIN-STABILITY-THRESHOLD)
          true ;; Default pass for other test types
        )
      )
    )
  )
)

;; Check equipment calibration status
(define-private (is-equipment-valid (equipment-id uint))
  (let ((equipment (map-get? manufacturing-equipment { equipment-id: equipment-id })))
    (match equipment
      equipment-data
      (and
        (get operational equipment-data)
        (is-eq (get validation-status equipment-data) VALIDATION-VALID)
        (> (get next-calibration-due equipment-data) block-height)
      )
      false
    )
  )
)

;; Calculate compliance score based on violations
(define-private (calculate-compliance-score (violations uint) (total-audits uint))
  (if (is-eq total-audits u0)
    u10000 ;; Perfect score if no audits yet
    (let ((violation-rate (/ (* violations u10000) total-audits)))
      (if (> violation-rate u10000)
        u0
        (- u10000 violation-rate)
      )
    )
  )
)

;; ========== PUBLIC FUNCTIONS ==========

;; Register pharmaceutical manufacturer
(define-public (register-manufacturer
    (company-name (string-ascii 64))
    (license-number (string-ascii 32))
    (facility-location (string-ascii 128))
    (contact-info (string-ascii 64))
    (initial-certifications (list 10 (string-ascii 32)))
  )
  (begin
    ;; Validate contract state and authorization
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (is-none (map-get? manufacturer-by-principal { owner: tx-sender })) ERR-INVALID-PARAMETERS)
    
    ;; Generate new manufacturer ID
    (let ((new-manufacturer-id (+ (var-get manufacturer-counter) u1)))
      (var-set manufacturer-counter new-manufacturer-id)
      
      ;; Create manufacturer record
      (map-set registered-manufacturers
        { manufacturer-id: new-manufacturer-id }
        {
          owner: tx-sender,
          company-name: company-name,
          license-number: license-number,
          gmp-certification-level: CERT-LEVEL-BASIC,
          registration-date: block-height,
          last-audit-date: u0,
          compliance-score: u10000, ;; Perfect initial score
          is-active: true,
          facility-location: facility-location,
          contact-info: contact-info,
          certifications: initial-certifications
        }
      )
      
      ;; Create principal mapping
      (map-set manufacturer-by-principal
        { owner: tx-sender }
        { manufacturer-id: new-manufacturer-id }
      )
      
      ;; Update statistics
      (var-set total-manufacturers (+ (var-get total-manufacturers) u1))
      
      (ok new-manufacturer-id)
    )
  )
)

;; Create manufacturing batch
(define-public (create-manufacturing-batch
    (batch-number (string-ascii 32))
    (product-name (string-ascii 64))
    (api-ingredient (string-ascii 32))
    (expiration-date uint)
    (batch-size uint)
    (formula-version (string-ascii 16))
    (production-line (string-ascii 16))
  )
  (let ((manufacturer-record (unwrap! (map-get? manufacturer-by-principal { owner: tx-sender }) ERR-MANUFACTURER-NOT-FOUND)))
    ;; Validate contract state and parameters
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (> batch-size u0) ERR-INVALID-PARAMETERS)
    (asserts! (> expiration-date block-height) ERR-INVALID-PARAMETERS)
    
    ;; Generate new batch ID
    (let ((new-batch-id (+ (var-get batch-counter) u1))
          (manufacturer-id (get manufacturer-id manufacturer-record)))
      (var-set batch-counter new-batch-id)
      
      ;; Create batch record
      (map-set manufacturing-batches
        { batch-id: new-batch-id }
        {
          manufacturer-id: manufacturer-id,
          batch-number: batch-number,
          product-name: product-name,
          api-ingredient: api-ingredient,
          manufacturing-date: block-height,
          expiration-date: expiration-date,
          batch-size: batch-size,
          formula-version: formula-version,
          production-line: production-line,
          quality-verified: false,
          certification-level: u0,
          overall-quality-score: u0,
          gmp-compliant: false,
          release-approved: false
        }
      )
      
      (ok new-batch-id)
    )
  )
)

;; Record quality test results
(define-public (record-quality-test
    (batch-id uint)
    (test-type uint)
    (test-method (string-ascii 32))
    (test-result uint)
    (equipment-id uint)
    (notes (string-ascii 256))
    (verification-hash (string-ascii 64))
  )
  (let ((batch (unwrap! (map-get? manufacturing-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
        (manufacturer-record (unwrap! (map-get? manufacturer-by-principal { owner: tx-sender }) ERR-MANUFACTURER-NOT-FOUND)))
    
    ;; Validate authorization and parameters
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (is-eq (get manufacturer-id batch) (get manufacturer-id manufacturer-record)) ERR-UNAUTHORIZED)
    (asserts! (is-valid-test-type test-type) ERR-INVALID-TEST-RESULT)
    (asserts! (is-equipment-valid equipment-id) ERR-EQUIPMENT-NOT-VALIDATED)
    
    ;; Generate new test ID
    (let ((new-test-id (+ (var-get test-counter) u1))
          (pass-threshold (get-test-threshold test-type))
          (test-passed (validate-test-result test-type test-result)))
      
      (var-set test-counter new-test-id)
      
      ;; Record quality test
      (map-set quality-tests
        { test-id: new-test-id }
        {
          batch-id: batch-id,
          test-type: test-type,
          test-date: block-height,
          tested-by: tx-sender,
          test-method: test-method,
          test-result: test-result,
          pass-threshold: pass-threshold,
          test-passed: test-passed,
          notes: notes,
          equipment-used: equipment-id,
          certified-by: tx-sender,
          verification-hash: verification-hash
        }
      )
      
      ;; Update statistics
      (var-set total-quality-tests (+ (var-get total-quality-tests) u1))
      
      (ok new-test-id)
    )
  )
)

;; Register and validate manufacturing equipment
(define-public (register-equipment
    (equipment-name (string-ascii 64))
    (equipment-type (string-ascii 32))
    (serial-number (string-ascii 32))
    (calibration-certificate (string-ascii 64))
    (calibration-valid-until uint)
  )
  (let ((manufacturer-record (unwrap! (map-get? manufacturer-by-principal { owner: tx-sender }) ERR-MANUFACTURER-NOT-FOUND)))
    ;; Validate contract state and parameters
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (> calibration-valid-until block-height) ERR-INVALID-PARAMETERS)
    
    ;; Generate new equipment ID
    (let ((new-equipment-id (+ (var-get equipment-counter) u1))
          (manufacturer-id (get manufacturer-id manufacturer-record)))
      
      (var-set equipment-counter new-equipment-id)
      
      ;; Register equipment
      (map-set manufacturing-equipment
        { equipment-id: new-equipment-id }
        {
          manufacturer-id: manufacturer-id,
          equipment-name: equipment-name,
          equipment-type: equipment-type,
          serial-number: serial-number,
          installation-date: block-height,
          last-calibration-date: block-height,
          next-calibration-due: calibration-valid-until,
          validation-status: VALIDATION-VALID,
          calibration-certificate: calibration-certificate,
          maintenance-history: (list),
          operational: true
        }
      )
      
      ;; Update statistics
      (var-set total-equipment-validated (+ (var-get total-equipment-validated) u1))
      
      (ok new-equipment-id)
    )
  )
)

;; Conduct regulatory audit
(define-public (conduct-regulatory-audit
    (manufacturer-id uint)
    (audit-type (string-ascii 32))
    (findings (list 20 (string-ascii 256)))
    (compliance-rating uint)
  )
  (begin
    ;; Validate authorization and parameters
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (or (is-regulatory-authority) (is-contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (<= compliance-rating u10000) ERR-INVALID-PARAMETERS)
    
    ;; Check manufacturer exists
    (let ((manufacturer (unwrap! (map-get? registered-manufacturers { manufacturer-id: manufacturer-id }) ERR-MANUFACTURER-NOT-FOUND)))
      
      ;; Generate new audit ID
      (let ((new-audit-id (+ (var-get audit-counter) u1))
            (violations-count (len findings)))
        
        (var-set audit-counter new-audit-id)
        
        ;; Record audit
        (map-set regulatory-audits
          { audit-id: new-audit-id }
          {
            manufacturer-id: manufacturer-id,
            auditor: tx-sender,
            audit-start-date: block-height,
            audit-end-date: block-height, ;; Simplified for this implementation
            audit-type: audit-type,
            findings: findings,
            violations-count: violations-count,
            compliance-rating: compliance-rating,
            corrective-action-required: (> violations-count u0),
            followup-required: (< compliance-rating u7500), ;; Require followup if < 75%
            audit-report-hash: "", ;; To be set separately
            status: "completed"
          }
        )
        
        ;; Update manufacturer compliance score
        (map-set registered-manufacturers
          { manufacturer-id: manufacturer-id }
          (merge manufacturer {
            last-audit-date: block-height,
            compliance-score: compliance-rating
          })
        )
        
        ;; Update statistics
        (var-set total-audits-completed (+ (var-get total-audits-completed) u1))
        (if (> violations-count u0)
          (var-set total-gmp-violations (+ (var-get total-gmp-violations) violations-count))
          true
        )
        
        (ok new-audit-id)
      )
    )
  )
)

;; Issue batch certification
(define-public (issue-batch-certification
    (batch-id uint)
    (certification-level uint)
    (certificate-hash (string-ascii 64))
  )
  (let ((batch (unwrap! (map-get? manufacturing-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND)))
    
    ;; Validate authorization and parameters
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (or (is-regulatory-authority) (is-contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (is-valid-cert-level certification-level) ERR-INVALID-CERTIFICATION)
    (asserts! (not (get quality-verified batch)) ERR-BATCH-ALREADY-CERTIFIED)
    
    ;; Generate certification ID
    (let ((new-certification-id (+ (var-get certification-counter) u1)))
      (var-set certification-counter new-certification-id)
      
      ;; Issue certification
      (map-set batch-certifications
        { certification-id: new-certification-id }
        {
          batch-id: batch-id,
          certification-level: certification-level,
          certified-by: tx-sender,
          certification-date: block-height,
          expiration-date: (+ block-height u26280), ;; ~1 year validity
          tests-passed: u0, ;; To be updated based on actual tests
          total-tests: u0,  ;; To be updated based on actual tests
          quality-score: (get overall-quality-score batch),
          certificate-hash: certificate-hash,
          valid: true
        }
      )
      
      ;; Update batch status
      (map-set manufacturing-batches
        { batch-id: batch-id }
        (merge batch {
          quality-verified: true,
          certification-level: certification-level,
          release-approved: true
        })
      )
      
      ;; Update statistics
      (var-set total-certified-batches (+ (var-get total-certified-batches) u1))
      
      (ok new-certification-id)
    )
  )
)

;; Helper function to get test threshold
(define-private (get-test-threshold (test-type uint))
  (if (is-eq test-type TEST-TYPE-PURITY)
    MIN-PURITY-THRESHOLD
    (if (is-eq test-type TEST-TYPE-POTENCY)
      MIN-POTENCY-THRESHOLD
      (if (is-eq test-type TEST-TYPE-CONTAMINATION)
        MAX-CONTAMINATION-THRESHOLD
        (if (is-eq test-type TEST-TYPE-STABILITY)
          MIN-STABILITY-THRESHOLD
          u5000 ;; Default threshold
        )
      )
    )
  )
)

;; ========== READ-ONLY FUNCTIONS ==========

;; Get manufacturer information
(define-read-only (get-manufacturer-info (manufacturer-id uint))
  (map-get? registered-manufacturers { manufacturer-id: manufacturer-id })
)

;; Get batch information
(define-read-only (get-batch-info (batch-id uint))
  (map-get? manufacturing-batches { batch-id: batch-id })
)

;; Get quality test information
(define-read-only (get-test-info (test-id uint))
  (map-get? quality-tests { test-id: test-id })
)

;; Get equipment information
(define-read-only (get-equipment-info (equipment-id uint))
  (map-get? manufacturing-equipment { equipment-id: equipment-id })
)

;; Get audit information
(define-read-only (get-audit-info (audit-id uint))
  (map-get? regulatory-audits { audit-id: audit-id })
)

;; Get certification information
(define-read-only (get-certification-info (certification-id uint))
  (map-get? batch-certifications { certification-id: certification-id })
)

;; Get manufacturer by principal
(define-read-only (get-manufacturer-by-principal (owner principal))
  (map-get? manufacturer-by-principal { owner: owner })
)

;; Get platform statistics
(define-read-only (get-platform-statistics)
  {
    total-manufacturers: (var-get total-manufacturers),
    total-certified-batches: (var-get total-certified-batches),
    total-quality-tests: (var-get total-quality-tests),
    total-equipment-validated: (var-get total-equipment-validated),
    total-audits-completed: (var-get total-audits-completed),
    total-gmp-violations: (var-get total-gmp-violations),
    platform-certification-rate: (var-get platform-certification-rate),
    contract-paused: (var-get contract-paused)
  }
)

;; Verify batch quality and certification status
(define-read-only (verify-batch-quality (batch-id uint))
  (let ((batch (map-get? manufacturing-batches { batch-id: batch-id })))
    (match batch
      batch-data
      {
        quality-verified: (get quality-verified batch-data),
        certification-level: (get certification-level batch-data),
        overall-quality-score: (get overall-quality-score batch-data),
        gmp-compliant: (get gmp-compliant batch-data),
        release-approved: (get release-approved batch-data),
        manufacturing-date: (get manufacturing-date batch-data),
        expiration-date: (get expiration-date batch-data)
      }
      {
        quality-verified: false,
        certification-level: u0,
        overall-quality-score: u0,
        gmp-compliant: false,
        release-approved: false,
        manufacturing-date: u0,
        expiration-date: u0
      }
    )
  )
)

;; Get GMP compliance status for manufacturer
(define-read-only (get-gmp-compliance-status (manufacturer-id uint))
  (let ((manufacturer (map-get? registered-manufacturers { manufacturer-id: manufacturer-id })))
    (match manufacturer
      manufacturer-data
      {
        compliance-score: (get compliance-score manufacturer-data),
        gmp-certification-level: (get gmp-certification-level manufacturer-data),
        last-audit-date: (get last-audit-date manufacturer-data),
        is-active: (get is-active manufacturer-data)
      }
      {
        compliance-score: u0,
        gmp-certification-level: u0,
        last-audit-date: u0,
        is-active: false
      }
    )
  )
)

;; ========== ADMIN FUNCTIONS ==========

;; Emergency pause/unpause contract
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set contract-paused paused)
    (ok paused)
  )
)

;; Update regulatory authority
(define-public (set-regulatory-authority (new-authority principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set regulatory-authority new-authority)
    (ok new-authority)
  )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set contract-owner new-owner)
    (ok new-owner)
  )
)
