;; title: HardDesign
;; version: 1.0.0
;; summary: On-chain IP registry for electronic hardware designs and component layout patents
;; description: A smart contract that enables tokenization and registration of electronic hardware designs,
;; component layouts, and related patents. Provides ownership tracking, licensing, and transfer capabilities.

;; ====================================
;; Constants
;; ====================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DESIGN-NOT-FOUND (err u101))
(define-constant ERR-DESIGN-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-METADATA (err u103))
(define-constant ERR-TRANSFER-FAILED (err u104))
(define-constant ERR-ALREADY-LICENSED (err u105))
(define-constant ERR-LICENSE-NOT-FOUND (err u106))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Design status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-SUSPENDED u2)
(define-constant STATUS-TRANSFERRED u3)

;; ====================================
;; Data Variables
;; ====================================

;; Counter for design IDs
(define-data-var design-id-nonce uint u0)

;; Counter for patent IDs
(define-data-var patent-id-nonce uint u0)

;; Registry fee in microSTX (0.1 STX)
(define-data-var registration-fee uint u100000)

;; ====================================
;; Data Maps
;; ====================================

;; Main design registry
;; Maps design ID to design details
(define-map designs
    { design-id: uint }
    {
        owner: principal,
        design-name: (string-ascii 100),
        design-hash: (buff 32),
        metadata-uri: (string-ascii 256),
        registered-at: uint,
        status: uint,
        category: (string-ascii 50)
    }
)

;; Component layout patents
;; Maps patent ID to patent details
(define-map patents
    { patent-id: uint }
    {
        owner: principal,
        design-id: uint,
        patent-number: (string-ascii 50),
        patent-hash: (buff 32),
        description: (string-ascii 256),
        filed-at: uint,
        expires-at: uint
    }
)

;; Design ownership history
(define-map design-transfers
    { design-id: uint, transfer-index: uint }
    {
        from: principal,
        to: principal,
        transferred-at: uint
    }
)

;; Track transfer count per design
(define-map design-transfer-count
    { design-id: uint }
    { count: uint }
)

;; Licensing agreements
(define-map licenses
    { design-id: uint, licensee: principal }
    {
        licensor: principal,
        granted-at: uint,
        expires-at: uint,
        royalty-rate: uint,
        is-active: bool
    }
)

;; User's designs (for easy lookup)
(define-map user-designs
    { owner: principal, index: uint }
    { design-id: uint }
)

;; Track design count per user
(define-map user-design-count
    { owner: principal }
    { count: uint }
)

;; ====================================
;; Private Functions
;; ====================================

;; Get next design ID
(define-private (get-next-design-id)
    (let ((current-id (var-get design-id-nonce)))
        (var-set design-id-nonce (+ current-id u1))
        current-id
    )
)

;; Get next patent ID
(define-private (get-next-patent-id)
    (let ((current-id (var-get patent-id-nonce)))
        (var-set patent-id-nonce (+ current-id u1))
        current-id
    )
)

;; Increment user design count
(define-private (increment-user-design-count (owner principal))
    (let ((current-count (default-to { count: u0 } (map-get? user-design-count { owner: owner }))))
        (map-set user-design-count
            { owner: owner }
            { count: (+ (get count current-count) u1) }
        )
        (get count current-count)
    )
)

;; ====================================
;; Read-Only Functions
;; ====================================

;; Get design details by ID
(define-read-only (get-design (design-id uint))
    (ok (map-get? designs { design-id: design-id }))
)

;; Get patent details by ID
(define-read-only (get-patent (patent-id uint))
    (ok (map-get? patents { patent-id: patent-id }))
)

;; Check if caller is design owner
(define-read-only (is-design-owner (design-id uint) (caller principal))
    (match (map-get? designs { design-id: design-id })
        design (ok (is-eq (get owner design) caller))
        (ok false)
    )
)

;; Get license details
(define-read-only (get-license (design-id uint) (licensee principal))
    (ok (map-get? licenses { design-id: design-id, licensee: licensee }))
)

;; Get total designs registered
(define-read-only (get-total-designs)
    (ok (var-get design-id-nonce))
)

;; Get total patents filed
(define-read-only (get-total-patents)
    (ok (var-get patent-id-nonce))
)

;; Get user's design count
(define-read-only (get-user-design-count (owner principal))
    (ok (default-to { count: u0 } (map-get? user-design-count { owner: owner })))
)

;; Get user's design by index
(define-read-only (get-user-design (owner principal) (index uint))
    (ok (map-get? user-designs { owner: owner, index: index }))
)

;; Get current registration fee
(define-read-only (get-registration-fee)
    (ok (var-get registration-fee))
)

;; Get design transfer history
(define-read-only (get-design-transfer (design-id uint) (transfer-index uint))
    (ok (map-get? design-transfers { design-id: design-id, transfer-index: transfer-index }))
)

;; Get total transfers for a design
(define-read-only (get-design-transfer-count (design-id uint))
    (ok (default-to { count: u0 } (map-get? design-transfer-count { design-id: design-id })))
)

;; ====================================
;; Public Functions
;; ====================================

;; Register a new hardware design
(define-public (register-design
    (design-name (string-ascii 100))
    (design-hash (buff 32))
    (metadata-uri (string-ascii 256))
    (category (string-ascii 50))
)
    (let
        (
            (new-design-id (get-next-design-id))
            (user-index (increment-user-design-count tx-sender))
            (fee (var-get registration-fee))
        )
        ;; Validate inputs
        (asserts! (> (len design-name) u0) ERR-INVALID-METADATA)
        (asserts! (> (len metadata-uri) u0) ERR-INVALID-METADATA)

        ;; Transfer registration fee to contract
        (try! (stx-transfer? fee tx-sender (as-contract tx-sender)))

        ;; Register the design
        (map-set designs
            { design-id: new-design-id }
            {
                owner: tx-sender,
                design-name: design-name,
                design-hash: design-hash,
                metadata-uri: metadata-uri,
                registered-at: stacks-block-height,
                status: STATUS-ACTIVE,
                category: category
            }
        )

        ;; Add to user's design list
        (map-set user-designs
            { owner: tx-sender, index: user-index }
            { design-id: new-design-id }
        )

        (ok new-design-id)
    )
)

;; File a patent for a design
(define-public (file-patent
    (design-id uint)
    (patent-number (string-ascii 50))
    (patent-hash (buff 32))
    (description (string-ascii 256))
    (expires-at uint)
)
    (let
        (
            (design (unwrap! (map-get? designs { design-id: design-id }) ERR-DESIGN-NOT-FOUND))
            (new-patent-id (get-next-patent-id))
        )
        ;; Only design owner can file patent
        (asserts! (is-eq (get owner design) tx-sender) ERR-NOT-AUTHORIZED)

        ;; Validate inputs
        (asserts! (> (len patent-number) u0) ERR-INVALID-METADATA)
        (asserts! (> expires-at stacks-block-height) ERR-INVALID-METADATA)

        ;; Register the patent
        (map-set patents
            { patent-id: new-patent-id }
            {
                owner: tx-sender,
                design-id: design-id,
                patent-number: patent-number,
                patent-hash: patent-hash,
                description: description,
                filed-at: stacks-block-height,
                expires-at: expires-at
            }
        )

        (ok new-patent-id)
    )
)

;; Transfer design ownership
(define-public (transfer-design (design-id uint) (new-owner principal))
    (let
        (
            (design (unwrap! (map-get? designs { design-id: design-id }) ERR-DESIGN-NOT-FOUND))
            (transfer-count (default-to { count: u0 } (map-get? design-transfer-count { design-id: design-id })))
        )
        ;; Only current owner can transfer
        (asserts! (is-eq (get owner design) tx-sender) ERR-NOT-AUTHORIZED)

        ;; Update design owner
        (map-set designs
            { design-id: design-id }
            (merge design { owner: new-owner, status: STATUS-TRANSFERRED })
        )

        ;; Record transfer history
        (map-set design-transfers
            { design-id: design-id, transfer-index: (get count transfer-count) }
            {
                from: tx-sender,
                to: new-owner,
                transferred-at: stacks-block-height
            }
        )

        ;; Update transfer count
        (map-set design-transfer-count
            { design-id: design-id }
            { count: (+ (get count transfer-count) u1) }
        )

        ;; Add to new owner's design list
        (let ((user-index (increment-user-design-count new-owner)))
            (map-set user-designs
                { owner: new-owner, index: user-index }
                { design-id: design-id }
            )
        )

        (ok true)
    )
)

;; Grant license to use a design
(define-public (grant-license
    (design-id uint)
    (licensee principal)
    (expires-at uint)
    (royalty-rate uint)
)
    (let
        (
            (design (unwrap! (map-get? designs { design-id: design-id }) ERR-DESIGN-NOT-FOUND))
            (existing-license (map-get? licenses { design-id: design-id, licensee: licensee }))
        )
        ;; Only design owner can grant license
        (asserts! (is-eq (get owner design) tx-sender) ERR-NOT-AUTHORIZED)

        ;; Check if already licensed
        (asserts! (is-none existing-license) ERR-ALREADY-LICENSED)

        ;; Validate inputs
        (asserts! (> expires-at stacks-block-height) ERR-INVALID-METADATA)
        (asserts! (<= royalty-rate u10000) ERR-INVALID-METADATA) ;; Max 100% (basis points)

        ;; Grant the license
        (map-set licenses
            { design-id: design-id, licensee: licensee }
            {
                licensor: tx-sender,
                granted-at: stacks-block-height,
                expires-at: expires-at,
                royalty-rate: royalty-rate,
                is-active: true
            }
        )

        (ok true)
    )
)

;; Revoke a license
(define-public (revoke-license (design-id uint) (licensee principal))
    (let
        (
            (design (unwrap! (map-get? designs { design-id: design-id }) ERR-DESIGN-NOT-FOUND))
            (license (unwrap! (map-get? licenses { design-id: design-id, licensee: licensee }) ERR-LICENSE-NOT-FOUND))
        )
        ;; Only licensor can revoke
        (asserts! (is-eq (get licensor license) tx-sender) ERR-NOT-AUTHORIZED)

        ;; Deactivate the license
        (map-set licenses
            { design-id: design-id, licensee: licensee }
            (merge license { is-active: false })
        )

        (ok true)
    )
)

;; Update design metadata URI
(define-public (update-metadata (design-id uint) (new-metadata-uri (string-ascii 256)))
    (let
        (
            (design (unwrap! (map-get? designs { design-id: design-id }) ERR-DESIGN-NOT-FOUND))
        )
        ;; Only owner can update
        (asserts! (is-eq (get owner design) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> (len new-metadata-uri) u0) ERR-INVALID-METADATA)

        ;; Update metadata
        (map-set designs
            { design-id: design-id }
            (merge design { metadata-uri: new-metadata-uri })
        )

        (ok true)
    )
)

;; Update design status (only owner)
(define-public (update-design-status (design-id uint) (new-status uint))
    (let
        (
            (design (unwrap! (map-get? designs { design-id: design-id }) ERR-DESIGN-NOT-FOUND))
        )
        ;; Only owner can update
        (asserts! (is-eq (get owner design) tx-sender) ERR-NOT-AUTHORIZED)

        ;; Update status
        (map-set designs
            { design-id: design-id }
            (merge design { status: new-status })
        )

        (ok true)
    )
)

;; Update registration fee (only contract owner)
(define-public (set-registration-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set registration-fee new-fee)
        (ok true)
    )
)

;; Withdraw collected fees (only contract owner)
(define-public (withdraw-fees (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (as-contract (stx-transfer? amount tx-sender recipient))
    )
)
