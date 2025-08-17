;; Compliance Registry Contract
;; Maintains regulatory compliance records and audit trails

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-COMPLIANCE-NOT-FOUND (err u501))
(define-constant ERR-INVALID-INPUT (err u502))
(define-constant ERR-AUDIT-NOT-FOUND (err u503))
(define-constant ERR-STANDARD-NOT-FOUND (err u504))
(define-constant ERR-EXPIRED-COMPLIANCE (err u505))

;; Data Variables
(define-data-var next-compliance-id uint u1)
(define-data-var next-audit-id uint u1)
(define-data-var contract-active bool true)

;; Data Maps
(define-map compliance-records
  { compliance-id: uint }
  {
    entity: principal,
    entity-type: (string-ascii 50),
    compliance-standard: (string-ascii 100),
    certification-body: principal,
    certificate-number: (string-ascii 100),
    issue-date: uint,
    expiry-date: uint,
    compliance-level: (string-ascii 50),
    scope: (string-ascii 500),
    requirements-met: (list 20 (string-ascii 100)),
    is-active: bool,
    last-review-date: uint
  }
)

(define-map audit-records
  { audit-id: uint }
  {
    audited-entity: principal,
    auditor: principal,
    audit-type: (string-ascii 50),
    audit-date: uint,
    standards-checked: (list 10 (string-ascii 100)),
    findings: (string-ascii 2000),
    non-conformities: (list 20 (string-ascii 200)),
    corrective-actions: (string-ascii 1000),
    audit-result: (string-ascii 20),
    next-audit-due: uint,
    is-passed: bool
  }
)

(define-map regulatory-standards
  { standard-id: (string-ascii 50) }
  {
    standard-name: (string-ascii 200),
    issuing-body: (string-ascii 100),
    version: (string-ascii 20),
    effective-date: uint,
    requirements: (string-ascii 2000),
    testing-procedures: (string-ascii 1000),
    compliance-criteria: (string-ascii 1000),
    industry-sectors: (list 10 (string-ascii 50)),
    is-mandatory: bool,
    is-current: bool
  }
)

(define-map compliance-violations
  { violation-id: uint }
  {
    violating-entity: principal,
    violation-type: (string-ascii 100),
    standard-violated: (string-ascii 100),
    violation-date: uint,
    severity-level: (string-ascii 20),
    description: (string-ascii 1000),
    corrective-action-required: (string-ascii 1000),
    deadline-for-correction: uint,
    status: (string-ascii 20),
    resolved-date: (optional uint)
  }
)

(define-map inspection-reports
  { inspection-id: uint }
  {
    inspected-entity: principal,
    inspector: principal,
    inspection-date: uint,
    inspection-type: (string-ascii 50),
    areas-inspected: (list 20 (string-ascii 100)),
    observations: (string-ascii 2000),
    recommendations: (string-ascii 1000),
    compliance-rating: uint,
    follow-up-required: bool,
    next-inspection-date: uint
  }
)

(define-map document-registry
  { document-id: uint }
  {
    document-type: (string-ascii 100),
    document-hash: (buff 32),
    owner: principal,
    creation-date: uint,
    expiry-date: (optional uint),
    compliance-standards: (list 10 (string-ascii 100)),
    access-level: (string-ascii 20),
    is-verified: bool,
    verification-date: (optional uint)
  }
)

;; Read-only functions

(define-read-only (get-compliance-record (compliance-id uint))
  (map-get? compliance-records { compliance-id: compliance-id })
)

(define-read-only (get-audit-record (audit-id uint))
  (map-get? audit-records { audit-id: audit-id })
)

(define-read-only (get-regulatory-standard (standard-id (string-ascii 50)))
  (map-get? regulatory-standards { standard-id: standard-id })
)

(define-read-only (get-compliance-violation (violation-id uint))
  (map-get? compliance-violations { violation-id: violation-id })
)

(define-read-only (get-inspection-report (inspection-id uint))
  (map-get? inspection-reports { inspection-id: inspection-id })
)

(define-read-only (get-document (document-id uint))
  (map-get? document-registry { document-id: document-id })
)

(define-read-only (get-next-compliance-id)
  (var-get next-compliance-id)
)

(define-read-only (get-next-audit-id)
  (var-get next-audit-id)
)

(define-read-only (is-contract-active)
  (var-get contract-active)
)

(define-read-only (is-compliance-current (compliance-id uint))
  (match (get-compliance-record compliance-id)
    compliance-data (and
      (get is-active compliance-data)
      (> (get expiry-date compliance-data) (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    false
  )
)

(define-read-only (validate-compliance-level (level (string-ascii 50)))
  (or
    (is-eq level "full-compliance")
    (is-eq level "conditional-compliance")
    (is-eq level "non-compliance")
    (is-eq level "pending-review")
  )
)

(define-read-only (validate-audit-result (result (string-ascii 20)))
  (or
    (is-eq result "passed")
    (is-eq result "failed")
    (is-eq result "conditional")
    (is-eq result "pending")
  )
)

(define-read-only (get-entity-compliance-status (entity principal))
  (let (
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    ;; Simplified - in production would check all compliance records for entity
    (ok "compliant")
  )
)

;; Public functions

(define-public (register-compliance-record
  (entity principal)
  (entity-type (string-ascii 50))
  (compliance-standard (string-ascii 100))
  (certificate-number (string-ascii 100))
  (expiry-date uint)
  (compliance-level (string-ascii 50))
  (scope (string-ascii 500))
  (requirements-met (list 20 (string-ascii 100)))
)
  (let (
    (compliance-id (var-get next-compliance-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> expiry-date current-time) ERR-INVALID-INPUT)
    (asserts! (> (len certificate-number) u0) ERR-INVALID-INPUT)
    (asserts! (validate-compliance-level compliance-level) ERR-INVALID-INPUT)

    (map-set compliance-records
      { compliance-id: compliance-id }
      {
        entity: entity,
        entity-type: entity-type,
        compliance-standard: compliance-standard,
        certification-body: tx-sender,
        certificate-number: certificate-number,
        issue-date: current-time,
        expiry-date: expiry-date,
        compliance-level: compliance-level,
        scope: scope,
        requirements-met: requirements-met,
        is-active: true,
        last-review-date: current-time
      }
    )

    (var-set next-compliance-id (+ compliance-id u1))
    (ok compliance-id)
  )
)

(define-public (conduct-audit
  (audited-entity principal)
  (audit-type (string-ascii 50))
  (standards-checked (list 10 (string-ascii 100)))
  (findings (string-ascii 2000))
  (non-conformities (list 20 (string-ascii 200)))
  (corrective-actions (string-ascii 1000))
  (audit-result (string-ascii 20))
  (next-audit-due uint)
)
  (let (
    (audit-id (var-get next-audit-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (validate-audit-result audit-result) ERR-INVALID-INPUT)
    (asserts! (> next-audit-due current-time) ERR-INVALID-INPUT)

    (map-set audit-records
      { audit-id: audit-id }
      {
        audited-entity: audited-entity,
        auditor: tx-sender,
        audit-type: audit-type,
        audit-date: current-time,
        standards-checked: standards-checked,
        findings: findings,
        non-conformities: non-conformities,
        corrective-actions: corrective-actions,
        audit-result: audit-result,
        next-audit-due: next-audit-due,
        is-passed: (is-eq audit-result "passed")
      }
    )

    (var-set next-audit-id (+ audit-id u1))
    (ok audit-id)
  )
)

(define-public (add-regulatory-standard
  (standard-id (string-ascii 50))
  (standard-name (string-ascii 200))
  (issuing-body (string-ascii 100))
  (version (string-ascii 20))
  (effective-date uint)
  (requirements (string-ascii 2000))
  (testing-procedures (string-ascii 1000))
  (compliance-criteria (string-ascii 1000))
  (industry-sectors (list 10 (string-ascii 50)))
  (is-mandatory bool)
)
  (let (
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> (len standard-name) u0) ERR-INVALID-INPUT)
    (asserts! (>= effective-date current-time) ERR-INVALID-INPUT)

    (map-set regulatory-standards
      { standard-id: standard-id }
      {
        standard-name: standard-name,
        issuing-body: issuing-body,
        version: version,
        effective-date: effective-date,
        requirements: requirements,
        testing-procedures: testing-procedures,
        compliance-criteria: compliance-criteria,
        industry-sectors: industry-sectors,
        is-mandatory: is-mandatory,
        is-current: true
      }
    )

    (ok true)
  )
)

(define-public (report-compliance-violation
  (violating-entity principal)
  (violation-type (string-ascii 100))
  (standard-violated (string-ascii 100))
  (severity-level (string-ascii 20))
  (description (string-ascii 1000))
  (corrective-action-required (string-ascii 1000))
  (deadline-for-correction uint)
)
  (let (
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> deadline-for-correction current-time) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)

    ;; Simplified violation ID generation
    (let ((violation-id u1))
      (map-set compliance-violations
        { violation-id: violation-id }
        {
          violating-entity: violating-entity,
          violation-type: violation-type,
          standard-violated: standard-violated,
          violation-date: current-time,
          severity-level: severity-level,
          description: description,
          corrective-action-required: corrective-action-required,
          deadline-for-correction: deadline-for-correction,
          status: "open",
          resolved-date: none
        }
      )

      (ok violation-id)
    )
  )
)

(define-public (register-compliance-document
  (document-type (string-ascii 100))
  (document-hash (buff 32))
  (expiry-date (optional uint))
  (compliance-standards (list 10 (string-ascii 100)))
  (access-level (string-ascii 20))
)
  (let (
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> (len document-type) u0) ERR-INVALID-INPUT)

    ;; Simplified document ID generation
    (let ((document-id u1))
      (map-set document-registry
        { document-id: document-id }
        {
          document-type: document-type,
          document-hash: document-hash,
          owner: tx-sender,
          creation-date: current-time,
          expiry-date: expiry-date,
          compliance-standards: compliance-standards,
          access-level: access-level,
          is-verified: false,
          verification-date: none
        }
      )

      (ok document-id)
    )
  )
)

;; Admin functions

(define-public (set-contract-active (active bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-active active)
    (ok true)
  )
)

(define-public (revoke-compliance (compliance-id uint) (reason (string-ascii 300)))
  (let (
    (compliance-data (unwrap! (get-compliance-record compliance-id) ERR-COMPLIANCE-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set compliance-records
      { compliance-id: compliance-id }
      (merge compliance-data { is-active: false })
    )

    (ok true)
  )
)
