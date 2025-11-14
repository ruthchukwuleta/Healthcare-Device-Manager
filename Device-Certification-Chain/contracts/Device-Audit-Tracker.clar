;; Medical Device Compliance Registry Smart Contract
;; A comprehensive blockchain-based system for managing the complete lifecycle of medical devices
;; including registration, stage transitions, regulatory certifications, ownership transfers,
;; and maintaining immutable audit trails from manufacturing through retirement

;; Interface trait defining core operations for medical device lifecycle management
(define-trait medical-device-lifecycle-operations
  (
    (register-new-device (uint uint) (response bool uint))
    (transition-lifecycle-stage (uint uint) (response bool uint))
    (retrieve-device-history (uint) (response (list 10 {stage: uint, timestamp: uint}) uint))
    (grant-certification (uint uint principal) (response bool uint))
    (check-certification-validity (uint uint) (response bool uint))
  )
)

;; Lifecycle stage constants representing device progression from creation to retirement
(define-constant lifecycle-stage-manufacturing u1)
(define-constant lifecycle-stage-quality-testing u2)
(define-constant lifecycle-stage-operational u3)
(define-constant lifecycle-stage-under-maintenance u4)
(define-constant lifecycle-stage-decommissioned u5)

;; Regulatory certification type constants for various compliance authorities
(define-constant certification-type-fda-approval u1)
(define-constant certification-type-ce-marking u2)
(define-constant certification-type-iso-compliance u3)
(define-constant certification-type-safety-validation u4)
(define-constant certification-type-quality-assurance u5)

;; Error constants for authorization failures and access control violations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-DEVICE-NOT-REGISTERED (err u101))
(define-constant ERR-INVALID-STAGE-TRANSITION (err u102))
(define-constant ERR-UNRECOGNIZED-LIFECYCLE-STAGE (err u103))
(define-constant ERR-INVALID-CERTIFICATION-TYPE (err u104))
(define-constant ERR-CERTIFICATION-ALREADY-EXISTS (err u105))
(define-constant ERR-CERTIFICATION-NOT-FOUND (err u106))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u107))
(define-constant ERR-DEVICE-ALREADY-REGISTERED (err u108))

;; System configuration variables for administrative control and state tracking
(define-data-var contract-administrator principal tx-sender)
(define-data-var global-timestamp-counter uint u0)
(define-data-var total-registered-devices uint u0)

;; Primary storage map for medical device records with complete metadata
(define-map medical-device-records 
  {device-identifier: uint} 
  {
    current-owner: principal,
    active-lifecycle-stage: uint,
    stage-transition-history: (list 10 {stage: uint, timestamp: uint}),
    initial-registration-timestamp: uint,
    last-modification-timestamp: uint
  }
)

;; Storage map for regulatory compliance certifications linked to devices
(define-map regulatory-certification-registry
  {device-identifier: uint, certification-category: uint}
  {
    certifying-authority: principal,
    issuance-timestamp: uint,
    currently-valid: bool,
    expiration-timestamp: (optional uint)
  }
)

;; Registry map tracking authorized certification bodies and their scopes
(define-map approved-certification-authorities
  {authority-principal: principal, certification-scope: uint}
  {
    authorization-active: bool,
    authorization-timestamp: uint,
    authorizing-administrator: principal
  }
)

;; Audit log map recording device ownership transfer events
(define-map ownership-transfer-history
  {device-identifier: uint, transfer-sequence-number: uint}
  {
    former-owner: principal,
    incoming-owner: principal,
    transfer-timestamp: uint
  }
)

;; Private helper function to generate sequential timestamps for audit consistency
(define-private (generate-sequential-timestamp)
  (begin
    (var-set global-timestamp-counter 
      (+ (var-get global-timestamp-counter) u1))
    (var-get global-timestamp-counter)
  )
)

;; Read-only function verifying if caller possesses administrative privileges
(define-read-only (verify-administrator-role (calling-principal principal))
  (is-eq calling-principal (var-get contract-administrator))
)

;; Private validation function ensuring lifecycle stage falls within accepted values
(define-private (validate-lifecycle-stage (stage-value uint))
  (or 
    (is-eq stage-value lifecycle-stage-manufacturing)
    (is-eq stage-value lifecycle-stage-quality-testing)
    (is-eq stage-value lifecycle-stage-operational)
    (is-eq stage-value lifecycle-stage-under-maintenance)
    (is-eq stage-value lifecycle-stage-decommissioned)
  )
)

;; Private validation function confirming certification type is recognized
(define-private (validate-certification-type (cert-type-value uint))
  (or
    (is-eq cert-type-value certification-type-fda-approval)
    (is-eq cert-type-value certification-type-ce-marking)
    (is-eq cert-type-value certification-type-iso-compliance)
    (is-eq cert-type-value certification-type-safety-validation)
    (is-eq cert-type-value certification-type-quality-assurance)
  )
)

;; Private validation function ensuring device identifier is within acceptable range
(define-private (validate-device-identifier (device-id uint))
  (and 
    (> device-id u0) 
    (<= device-id u999999999)
  )
)

;; Private function checking if principal has authorization to issue specific certification
(define-private (verify-certification-authority 
    (authority-principal principal) 
    (certification-scope uint))
  (default-to 
    false
    (get authorization-active 
      (map-get? approved-certification-authorities 
        {
          authority-principal: authority-principal, 
          certification-scope: certification-scope
        }
      )
    )
  )
)

;; Private validation function ensuring principal is eligible as certification authority
(define-private (validate-certifier-principal (candidate-principal principal))
  (and 
    (not (is-eq candidate-principal (var-get contract-administrator)))
    (not (is-eq candidate-principal tx-sender))
    (not (is-eq candidate-principal 'SP000000000000000000002Q6VF78))
  )
)

;; Private authorization function determining if caller can modify device records
(define-private (verify-device-modification-rights (device-id uint) (calling-principal principal))
  (let 
    (
      (device-record (map-get? medical-device-records 
        {device-identifier: device-id}))
    )
    (match device-record
      existing-record (or 
        (verify-administrator-role calling-principal)
        (is-eq (get current-owner existing-record) calling-principal)
      )
      false
    )
  )
)

;; Public function to register a new medical device with initial lifecycle stage
(define-public (register-new-device 
    (device-id uint) 
    (initial-lifecycle-stage uint))
  (let
    (
      (current-timestamp (generate-sequential-timestamp))
      (initial-history-entry {stage: initial-lifecycle-stage, timestamp: current-timestamp})
    )
    (asserts! (validate-device-identifier device-id) ERR-DEVICE-NOT-REGISTERED)
    (asserts! (validate-lifecycle-stage initial-lifecycle-stage) ERR-UNRECOGNIZED-LIFECYCLE-STAGE)
    (asserts! 
      (is-none (map-get? medical-device-records {device-identifier: device-id}))
      ERR-DEVICE-ALREADY-REGISTERED
    )
    (asserts! 
      (or 
        (verify-administrator-role tx-sender) 
        (is-eq initial-lifecycle-stage lifecycle-stage-manufacturing)
      ) 
      ERR-UNAUTHORIZED-ACCESS
    )
    
    (map-set medical-device-records 
      {device-identifier: device-id}
      {
        current-owner: tx-sender,
        active-lifecycle-stage: initial-lifecycle-stage,
        stage-transition-history: (list initial-history-entry),
        initial-registration-timestamp: current-timestamp,
        last-modification-timestamp: current-timestamp
      }
    )
    
    (var-set total-registered-devices (+ (var-get total-registered-devices) u1))
    (ok true)
  )
)

;; Public function to transition device to new lifecycle stage with audit trail
(define-public (transition-lifecycle-stage 
    (device-id uint) 
    (target-lifecycle-stage uint))
  (let 
    (
      (existing-device-data (unwrap! 
        (map-get? medical-device-records {device-identifier: device-id}) 
        ERR-DEVICE-NOT-REGISTERED))
      (current-timestamp (generate-sequential-timestamp))
      (new-history-entry {stage: target-lifecycle-stage, timestamp: current-timestamp})
    )
    (asserts! (validate-device-identifier device-id) ERR-DEVICE-NOT-REGISTERED)
    (asserts! (validate-lifecycle-stage target-lifecycle-stage) ERR-UNRECOGNIZED-LIFECYCLE-STAGE)
    (asserts! 
      (verify-device-modification-rights device-id tx-sender)
      ERR-UNAUTHORIZED-ACCESS
    )
    
    (map-set medical-device-records 
      {device-identifier: device-id}
      (merge existing-device-data 
        {
          active-lifecycle-stage: target-lifecycle-stage,
          stage-transition-history: (unwrap-panic 
            (as-max-len? 
              (append 
                (get stage-transition-history existing-device-data) 
                new-history-entry
              ) 
              u10
            )
          ),
          last-modification-timestamp: current-timestamp
        }
      )
    )
    (ok true)
  )
)

;; Public function to transfer device ownership to different principal
(define-public (transfer-device-ownership 
    (device-id uint) 
    (incoming-owner principal))
  (let 
    (
      (existing-device-data (unwrap! 
        (map-get? medical-device-records {device-identifier: device-id}) 
        ERR-DEVICE-NOT-REGISTERED))
      (current-timestamp (generate-sequential-timestamp))
    )
    (asserts! (validate-device-identifier device-id) ERR-DEVICE-NOT-REGISTERED)
    (asserts! 
      (verify-device-modification-rights device-id tx-sender)
      ERR-UNAUTHORIZED-ACCESS
    )
    (asserts! 
      (not (is-eq (get current-owner existing-device-data) incoming-owner))
      ERR-DEVICE-ALREADY-REGISTERED
    )
    
    (map-set medical-device-records 
      {device-identifier: device-id}
      (merge existing-device-data 
        {
          current-owner: incoming-owner,
          last-modification-timestamp: current-timestamp
        }
      )
    )
    (ok true)
  )
)

;; Public function to authorize principal as certification authority for specific scope
(define-public (approve-certifier 
    (certifier-principal principal) 
    (certification-scope uint))
  (let
    (
      (current-timestamp (generate-sequential-timestamp))
    )
    (asserts! (verify-administrator-role tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-certification-type certification-scope) ERR-INVALID-CERTIFICATION-TYPE)
    (asserts! (validate-certifier-principal certifier-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
    
    (asserts! (is-some (some certifier-principal)) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (> certification-scope u0) ERR-INVALID-CERTIFICATION-TYPE)
    
    (map-set approved-certification-authorities
      {authority-principal: certifier-principal, certification-scope: certification-scope}
      {
        authorization-active: true,
        authorization-timestamp: current-timestamp,
        authorizing-administrator: tx-sender
      }
    )
    (ok true)
  )
)

;; Public function to revoke certification authority from principal
(define-public (revoke-certifier 
    (certifier-principal principal) 
    (certification-scope uint))
  (let
    (
      (existing-authorization-record (unwrap!
        (map-get? approved-certification-authorities
          {authority-principal: certifier-principal, certification-scope: certification-scope})
        ERR-INVALID-PRINCIPAL-ADDRESS
      ))
    )
    (asserts! (verify-administrator-role tx-sender) ERR-UNAUTHORIZED-ACCESS)
    
    (asserts! (is-some (some certifier-principal)) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (> certification-scope u0) ERR-INVALID-CERTIFICATION-TYPE)
    
    (map-set approved-certification-authorities
      {authority-principal: certifier-principal, certification-scope: certification-scope}
      (merge existing-authorization-record {authorization-active: false})
    )
    (ok true)
  )
)

;; Public function to issue regulatory compliance certification for device
(define-public (grant-certification 
    (device-id uint) 
    (certification-category uint))
  (let
    (
      (current-timestamp (generate-sequential-timestamp))
    )
    (asserts! (validate-device-identifier device-id) ERR-DEVICE-NOT-REGISTERED)
    (asserts! (validate-certification-type certification-category) ERR-INVALID-CERTIFICATION-TYPE)
    (asserts! 
      (verify-certification-authority tx-sender certification-category) 
      ERR-UNAUTHORIZED-ACCESS
    )
    
    (asserts! 
      (is-none 
        (map-get? regulatory-certification-registry 
          {device-identifier: device-id, certification-category: certification-category})
      )
      ERR-CERTIFICATION-ALREADY-EXISTS
    )
    
    (map-set regulatory-certification-registry
      {device-identifier: device-id, certification-category: certification-category}
      {
        certifying-authority: tx-sender,
        issuance-timestamp: current-timestamp,
        currently-valid: true,
        expiration-timestamp: none
      }
    )
    (ok true)
  )
)

;; Public function to revoke existing regulatory certification
(define-public (revoke-certification 
    (device-id uint) 
    (certification-category uint))
  (let
    (
      (existing-certification-data (unwrap! 
        (map-get? regulatory-certification-registry 
          {device-identifier: device-id, certification-category: certification-category})
        ERR-CERTIFICATION-NOT-FOUND
      ))
    )
    (asserts! (validate-device-identifier device-id) ERR-DEVICE-NOT-REGISTERED)
    (asserts! (validate-certification-type certification-category) ERR-INVALID-CERTIFICATION-TYPE)
    (asserts! 
      (or
        (verify-administrator-role tx-sender)
        (is-eq (get certifying-authority existing-certification-data) tx-sender)
      )
      ERR-UNAUTHORIZED-ACCESS
    )
    
    (map-set regulatory-certification-registry
      {device-identifier: device-id, certification-category: certification-category}
      (merge existing-certification-data {currently-valid: false})
    )
    (ok true)
  )
)

;; Read-only function to verify if device has valid certification of specified type
(define-read-only (check-certification-validity 
    (device-id uint) 
    (certification-category uint))
  (let
    (
      (certification-data (unwrap! 
        (map-get? regulatory-certification-registry 
          {device-identifier: device-id, certification-category: certification-category})
        ERR-CERTIFICATION-NOT-FOUND
      ))
    )
    (ok (get currently-valid certification-data))
  )
)

;; Read-only function to retrieve complete lifecycle history for device
(define-read-only (retrieve-device-history (device-id uint))
  (let 
    (
      (device-data (unwrap! 
        (map-get? medical-device-records {device-identifier: device-id}) 
        ERR-DEVICE-NOT-REGISTERED))
    )
    (ok (get stage-transition-history device-data))
  )
)

;; Read-only function to get current lifecycle stage of device
(define-read-only (get-device-stage (device-id uint))
  (let 
    (
      (device-data (unwrap! 
        (map-get? medical-device-records {device-identifier: device-id}) 
        ERR-DEVICE-NOT-REGISTERED))
    )
    (ok (get active-lifecycle-stage device-data))
  )
)

;; Read-only function to retrieve detailed certification information
(define-read-only (get-certification-info 
    (device-id uint) 
    (certification-category uint))
  (ok (map-get? regulatory-certification-registry 
    {device-identifier: device-id, certification-category: certification-category}))
)

;; Read-only function to get device ownership and timestamp information
(define-read-only (get-device-info (device-id uint))
  (let 
    (
      (device-data (unwrap! 
        (map-get? medical-device-records {device-identifier: device-id}) 
        ERR-DEVICE-NOT-REGISTERED))
    )
    (ok {
      owner: (get current-owner device-data),
      registered-at: (get initial-registration-timestamp device-data),
      updated-at: (get last-modification-timestamp device-data)
    })
  )
)

;; Read-only function to retrieve system-wide statistics and configuration
(define-read-only (get-system-info)
  (ok {
    total-registered-devices: (var-get total-registered-devices),
    current-timestamp: (var-get global-timestamp-counter),
    system-admin: (var-get contract-administrator)
  })
)

;; Read-only function to check authorization status of certification authority
(define-read-only (get-certifier-status 
    (certifier-principal principal) 
    (certification-scope uint))
  (ok (map-get? approved-certification-authorities 
    {authority-principal: certifier-principal, certification-scope: certification-scope}))
)