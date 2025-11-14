;; Smart Prenuptial Agreement Contract
;; A robust contract for managing prenuptial agreements on-chain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-both-must-sign (err u105))
(define-constant err-already-signed (err u106))
(define-constant err-not-active (err u107))
(define-constant err-invalid-percentage (err u108))
(define-constant err-cannot-modify (err u109))
(define-constant err-invalid-input (err u110))
(define-constant max-value u1000000000000)

;; Data Variables
(define-data-var agreement-nonce uint u0)

;; Agreement Status
(define-map agreements
    uint
    {
        party-a: principal,
        party-b: principal,
        asset-split-a: uint,
        asset-split-b: uint,
        debt-responsibility-a: uint,
        debt-responsibility-b: uint,
        custody-terms: (string-ascii 256),
        created-at: uint,
        status: (string-ascii 20),
        party-a-signed: bool,
        party-b-signed: bool,
        effective-date: uint
    }
)

;; Asset Registry per Agreement
(define-map agreement-assets
    {agreement-id: uint, asset-id: uint}
    {
        asset-name: (string-ascii 100),
        asset-value: uint,
        owner: principal,
        description: (string-ascii 256)
    }
)

(define-map asset-count uint uint)

;; Debt Registry per Agreement
(define-map agreement-debts
    {agreement-id: uint, debt-id: uint}
    {
        debt-name: (string-ascii 100),
        debt-amount: uint,
        responsible-party: principal,
        description: (string-ascii 256)
    }
)

(define-map debt-count uint uint)

;; Amendment History
(define-map amendments
    {agreement-id: uint, amendment-id: uint}
    {
        amended-by: principal,
        amendment-details: (string-ascii 500),
        timestamp: uint,
        approved-by-both: bool
    }
)

(define-map amendment-count uint uint)

;; Dispute Records
(define-map disputes
    {agreement-id: uint, dispute-id: uint}
    {
        filed-by: principal,
        dispute-reason: (string-ascii 500),
        timestamp: uint,
        resolved: bool
    }
)

(define-map dispute-count uint uint)

;; Read-Only Functions
(define-read-only (get-agreement (agreement-id uint))
    (ok (map-get? agreements agreement-id))
)

(define-read-only (get-asset (agreement-id uint) (asset-id uint))
    (ok (map-get? agreement-assets {agreement-id: agreement-id, asset-id: asset-id}))
)

(define-read-only (get-debt (agreement-id uint) (debt-id uint))
    (ok (map-get? agreement-debts {agreement-id: agreement-id, debt-id: debt-id}))
)

(define-read-only (get-asset-count (agreement-id uint))
    (ok (default-to u0 (map-get? asset-count agreement-id)))
)

(define-read-only (get-debt-count (agreement-id uint))
    (ok (default-to u0 (map-get? debt-count agreement-id)))
)

(define-read-only (get-amendment (agreement-id uint) (amendment-id uint))
    (ok (map-get? amendments {agreement-id: agreement-id, amendment-id: amendment-id}))
)

(define-read-only (get-dispute (agreement-id uint) (dispute-id uint))
    (ok (map-get? disputes {agreement-id: agreement-id, dispute-id: dispute-id}))
)

(define-read-only (is-party-to-agreement (agreement-id uint) (party principal))
    (match (map-get? agreements agreement-id)
        agreement (ok (or (is-eq (get party-a agreement) party) 
                         (is-eq (get party-b agreement) party)))
        (ok false)
    )
)

;; Private Functions
(define-private (validate-percentage-split (split-a uint) (split-b uint))
    (and 
        (<= split-a u100)
        (<= split-b u100)
        (is-eq (+ split-a split-b) u100)
    )
)

(define-private (validate-uint-input (value uint))
    (<= value max-value)
)

(define-private (validate-string-100 (text (string-ascii 100)))
    (> (len text) u0)
)

(define-private (validate-string-256 (text (string-ascii 256)))
    (> (len text) u0)
)

(define-private (validate-string-500 (text (string-ascii 500)))
    (> (len text) u0)
)

;; Public Functions
(define-public (create-agreement 
    (party-b principal)
    (asset-split-a uint)
    (asset-split-b uint)
    (debt-responsibility-a uint)
    (debt-responsibility-b uint)
    (custody-terms (string-ascii 256)))
    (let
        (
            (new-id (+ (var-get agreement-nonce) u1))
        )
        (asserts! (<= asset-split-a u100) err-invalid-percentage)
        (asserts! (<= asset-split-b u100) err-invalid-percentage)
        (asserts! (<= debt-responsibility-a u100) err-invalid-percentage)
        (asserts! (<= debt-responsibility-b u100) err-invalid-percentage)
        (asserts! (validate-percentage-split asset-split-a asset-split-b) err-invalid-percentage)
        (asserts! (validate-percentage-split debt-responsibility-a debt-responsibility-b) err-invalid-percentage)
        (asserts! (not (is-eq party-b tx-sender)) err-invalid-input)
        (asserts! (validate-string-256 custody-terms) err-invalid-input)
        (map-set agreements new-id {
            party-a: tx-sender,
            party-b: party-b,
            asset-split-a: asset-split-a,
            asset-split-b: asset-split-b,
            debt-responsibility-a: debt-responsibility-a,
            debt-responsibility-b: debt-responsibility-b,
            custody-terms: custody-terms,
            created-at: block-height,
            status: "pending",
            party-a-signed: true,
            party-b-signed: false,
            effective-date: u0
        })
        (var-set agreement-nonce new-id)
        (ok new-id)
    )
)

(define-public (sign-agreement (agreement-id uint))
    (let
        (
            (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
        )
        (asserts! (is-eq (get party-b agreement) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status agreement) "pending") err-invalid-status)
        (asserts! (not (get party-b-signed agreement)) err-already-signed)
        (map-set agreements agreement-id (merge agreement {
            party-b-signed: true,
            status: "active",
            effective-date: block-height
        }))
        (ok true)
    )
)

(define-public (add-asset 
    (agreement-id uint)
    (asset-name (string-ascii 100))
    (asset-value uint)
    (owner principal)
    (description (string-ascii 256)))
    (let
        (
            (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
            (current-count (default-to u0 (map-get? asset-count agreement-id)))
            (new-asset-id (+ current-count u1))
        )
        (asserts! (or (is-eq (get party-a agreement) tx-sender) 
                     (is-eq (get party-b agreement) tx-sender)) err-unauthorized)
        (asserts! (is-eq (get status agreement) "pending") err-cannot-modify)
        (asserts! (validate-uint-input asset-value) err-invalid-input)
        (asserts! (validate-string-100 asset-name) err-invalid-input)
        (asserts! (validate-string-256 description) err-invalid-input)
        (asserts! (or (is-eq owner (get party-a agreement))
                     (is-eq owner (get party-b agreement))) err-invalid-input)
        (map-set agreement-assets {agreement-id: agreement-id, asset-id: new-asset-id} {
            asset-name: asset-name,
            asset-value: asset-value,
            owner: owner,
            description: description
        })
        (map-set asset-count agreement-id new-asset-id)
        (ok new-asset-id)
    )
)

(define-public (add-debt 
    (agreement-id uint)
    (debt-name (string-ascii 100))
    (debt-amount uint)
    (responsible-party principal)
    (description (string-ascii 256)))
    (let
        (
            (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
            (current-count (default-to u0 (map-get? debt-count agreement-id)))
            (new-debt-id (+ current-count u1))
        )
        (asserts! (or (is-eq (get party-a agreement) tx-sender) 
                     (is-eq (get party-b agreement) tx-sender)) err-unauthorized)
        (asserts! (is-eq (get status agreement) "pending") err-cannot-modify)
        (asserts! (validate-uint-input debt-amount) err-invalid-input)
        (asserts! (validate-string-100 debt-name) err-invalid-input)
        (asserts! (validate-string-256 description) err-invalid-input)
        (asserts! (or (is-eq responsible-party (get party-a agreement))
                     (is-eq responsible-party (get party-b agreement))) err-invalid-input)
        (map-set agreement-debts {agreement-id: agreement-id, debt-id: new-debt-id} {
            debt-name: debt-name,
            debt-amount: debt-amount,
            responsible-party: responsible-party,
            description: description
        })
        (map-set debt-count agreement-id new-debt-id)
        (ok new-debt-id)
    )
)

(define-public (propose-amendment 
    (agreement-id uint)
    (amendment-details (string-ascii 500)))
    (let
        (
            (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
            (current-count (default-to u0 (map-get? amendment-count agreement-id)))
            (new-amendment-id (+ current-count u1))
        )
        (asserts! (or (is-eq (get party-a agreement) tx-sender) 
                     (is-eq (get party-b agreement) tx-sender)) err-unauthorized)
        (asserts! (is-eq (get status agreement) "active") err-not-active)
        (asserts! (validate-string-500 amendment-details) err-invalid-input)
        (map-set amendments {agreement-id: agreement-id, amendment-id: new-amendment-id} {
            amended-by: tx-sender,
            amendment-details: amendment-details,
            timestamp: block-height,
            approved-by-both: false
        })
        (map-set amendment-count agreement-id new-amendment-id)
        (ok new-amendment-id)
    )
)

(define-public (file-dispute 
    (agreement-id uint)
    (dispute-reason (string-ascii 500)))
    (let
        (
            (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
            (current-count (default-to u0 (map-get? dispute-count agreement-id)))
            (new-dispute-id (+ current-count u1))
        )
        (asserts! (or (is-eq (get party-a agreement) tx-sender) 
                     (is-eq (get party-b agreement) tx-sender)) err-unauthorized)
        (asserts! (validate-string-500 dispute-reason) err-invalid-input)
        (map-set disputes {agreement-id: agreement-id, dispute-id: new-dispute-id} {
            filed-by: tx-sender,
            dispute-reason: dispute-reason,
            timestamp: block-height,
            resolved: false
        })
        (map-set dispute-count agreement-id new-dispute-id)
        (map-set agreements agreement-id (merge agreement {status: "disputed"}))
        (ok new-dispute-id)
    )
)

(define-public (resolve-dispute (agreement-id uint) (dispute-id uint))
    (let
        (
            (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
            (dispute (unwrap! (map-get? disputes {agreement-id: agreement-id, dispute-id: dispute-id}) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> agreement-id u0) err-invalid-input)
        (asserts! (> dispute-id u0) err-invalid-input)
        (map-set disputes {agreement-id: agreement-id, dispute-id: dispute-id} 
            (merge dispute {resolved: true}))
        (map-set agreements agreement-id (merge agreement {status: "active"}))
        (ok true)
    )
)

(define-public (terminate-agreement (agreement-id uint))
    (let
        (
            (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
        )
        (asserts! (or (is-eq (get party-a agreement) tx-sender) 
                     (is-eq (get party-b agreement) tx-sender)) err-unauthorized)
        (map-set agreements agreement-id (merge agreement {status: "terminated"}))
        (ok true)
    )
)