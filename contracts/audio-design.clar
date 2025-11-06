;; Entertainment Venue Audio Design Platform

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))

(define-data-var venue-counter uint u0)
(define-data-var treatment-counter uint u0)

(define-map venues
  { venue-id: uint }
  {
    venue-owner: principal,
    venue-name: (string-ascii 100),
    venue-type: (string-ascii 50),
    dimensions: (string-ascii 100),
    consultant: principal,
    acoustic-rating: uint,
    project-status: (string-ascii 20)
  }
)

(define-map acoustic-modeling
  { venue-id: uint }
  {
    reverberation-time: uint,
    sound-pressure-level: uint,
    frequency-response: (string-ascii 200),
    coverage-pattern: (string-ascii 200),
    modeling-date: uint
  }
)

(define-map treatment-recommendations
  { treatment-id: uint }
  {
    venue-id: uint,
    treatment-type: (string-ascii 100),
    location: (string-ascii 100),
    estimated-cost: uint,
    priority-level: uint,
    expected-improvement: (string-ascii 200)
  }
)

(define-map system-integration
  { venue-id: uint }
  {
    speaker-system: (string-ascii 100),
    amplification: (string-ascii 100),
    signal-processing: (string-ascii 100),
    installation-cost: uint,
    integration-notes: (string-ascii 200)
  }
)

(define-map performance-verification
  { venue-id: uint, test-id: uint }
  {
    test-date: uint,
    measured-parameters: (string-ascii 200),
    compliance-status: bool,
    verification-notes: (string-ascii 200)
  }
)

(define-map acoustic-consultants
  { consultant: principal }
  { authorized: bool }
)

(define-public (add-consultant (consultant principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set acoustic-consultants { consultant: consultant } { authorized: true }))
  )
)

(define-read-only (is-consultant (check-principal principal))
  (default-to false (get authorized (map-get? acoustic-consultants { consultant: check-principal })))
)

(define-public (register-venue
  (venue-name (string-ascii 100))
  (venue-type (string-ascii 50))
  (dimensions (string-ascii 100)))
  (let
    (
      (venue-id (+ (var-get venue-counter) u1))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-consultant tx-sender)) err-unauthorized)
    
    (map-set venues
      { venue-id: venue-id }
      {
        venue-owner: tx-sender,
        venue-name: venue-name,
        venue-type: venue-type,
        dimensions: dimensions,
        consultant: tx-sender,
        acoustic-rating: u0,
        project-status: "modeling"
      }
    )
    
    (var-set venue-counter venue-id)
    (ok venue-id)
  )
)

(define-public (add-acoustic-model
  (venue-id uint)
  (reverberation-time uint)
  (sound-pressure-level uint)
  (frequency-response (string-ascii 200))
  (coverage-pattern (string-ascii 200)))
  (let
    (
      (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get consultant venue))) err-unauthorized)
    
    (ok (map-set acoustic-modeling
      { venue-id: venue-id }
      {
        reverberation-time: reverberation-time,
        sound-pressure-level: sound-pressure-level,
        frequency-response: frequency-response,
        coverage-pattern: coverage-pattern,
        modeling-date: burn-block-height
      }
    ))
  )
)

(define-public (recommend-treatment
  (venue-id uint)
  (treatment-type (string-ascii 100))
  (location (string-ascii 100))
  (estimated-cost uint)
  (priority-level uint)
  (expected-improvement (string-ascii 200)))
  (let
    (
      (treatment-id (+ (var-get treatment-counter) u1))
      (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get consultant venue))) err-unauthorized)
    
    (map-set treatment-recommendations
      { treatment-id: treatment-id }
      {
        venue-id: venue-id,
        treatment-type: treatment-type,
        location: location,
        estimated-cost: estimated-cost,
        priority-level: priority-level,
        expected-improvement: expected-improvement
      }
    )
    
    (var-set treatment-counter treatment-id)
    (ok treatment-id)
  )
)

(define-public (document-system-integration
  (venue-id uint)
  (speaker-system (string-ascii 100))
  (amplification (string-ascii 100))
  (signal-processing (string-ascii 100))
  (installation-cost uint)
  (integration-notes (string-ascii 200)))
  (let
    (
      (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get consultant venue))) err-unauthorized)
    
    (ok (map-set system-integration
      { venue-id: venue-id }
      {
        speaker-system: speaker-system,
        amplification: amplification,
        signal-processing: signal-processing,
        installation-cost: installation-cost,
        integration-notes: integration-notes
      }
    ))
  )
)

(define-public (record-performance-test
  (venue-id uint)
  (test-id uint)
  (measured-parameters (string-ascii 200))
  (compliance-status bool)
  (verification-notes (string-ascii 200)))
  (let
    (
      (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get consultant venue))) err-unauthorized)
    
    (ok (map-set performance-verification
      { venue-id: venue-id, test-id: test-id }
      {
        test-date: burn-block-height,
        measured-parameters: measured-parameters,
        compliance-status: compliance-status,
        verification-notes: verification-notes
      }
    ))
  )
)

(define-public (update-venue-rating (venue-id uint) (new-rating uint))
  (let
    (
      (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get consultant venue))) err-unauthorized)
    
    (ok (map-set venues
      { venue-id: venue-id }
      (merge venue { acoustic-rating: new-rating })
    ))
  )
)

(define-read-only (get-venue (venue-id uint))
  (ok (map-get? venues { venue-id: venue-id }))
)

(define-read-only (get-acoustic-model (venue-id uint))
  (ok (map-get? acoustic-modeling { venue-id: venue-id }))
)

(define-read-only (get-treatment (treatment-id uint))
  (ok (map-get? treatment-recommendations { treatment-id: treatment-id }))
)

(define-read-only (get-system-integration (venue-id uint))
  (ok (map-get? system-integration { venue-id: venue-id }))
)

(define-read-only (get-performance-test (venue-id uint) (test-id uint))
  (ok (map-get? performance-verification { venue-id: venue-id, test-id: test-id }))
)

(define-read-only (get-venue-count)
  (ok (var-get venue-counter))
)

