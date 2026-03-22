;; Sigil - Brand Identity and Visual Trademark Ledger
;; Logos, color systems, and design language registered with immutable timestamps
;; Each registration is permanently recorded on-chain with a block-height timestamp

;; ============================================================
;; Constants
;; ============================================================

(define-constant CONTRACT-OWNER tx-sender)

(define-constant ERR-NOT-AUTHORIZED        (err u100))
(define-constant ERR-ALREADY-REGISTERED    (err u101))
(define-constant ERR-NOT-FOUND             (err u102))
(define-constant ERR-INVALID-INPUT         (err u103))
(define-constant ERR-NOT-OWNER             (err u104))
(define-constant ERR-TRANSFER-BLOCKED      (err u105))
(define-constant ERR-ALREADY-REVOKED       (err u106))
(define-constant ERR-VERSION-EXISTS        (err u107))
(define-constant ERR-ENDORSEMENT-EXISTS    (err u108))

;; Brand categories
(define-constant CATEGORY-LOGO        u1)
(define-constant CATEGORY-COLOR       u2)
(define-constant CATEGORY-TYPOGRAPHY  u3)
(define-constant CATEGORY-ICON        u4)
(define-constant CATEGORY-MOTION      u5)
(define-constant CATEGORY-SYSTEM      u6)

;; Max limits
(define-constant MAX-TAGS   u8)
(define-constant MAX-COLORS u16)
(define-constant MAX-FONTS  u8)

;; ============================================================
;; Data Variables
;; ============================================================

(define-data-var next-sigil-id     uint u1)
(define-data-var next-version-id   uint u1)
(define-data-var total-registered  uint u0)
(define-data-var total-revoked     uint u0)

;; ============================================================
;; Data Maps
;; ============================================================

;; Primary sigil registry -- each sigil is a distinct brand-identity asset
(define-map sigils
  { sigil-id: uint }
  {
    owner:          principal,
    name:           (string-ascii 64),
    description:    (string-ascii 256),
    category:       uint,
    asset-hash:     (string-ascii 64),   ;; SHA-256 or IPFS CID of the primary asset
    metadata-uri:   (string-ascii 256),  ;; URI pointing to off-chain metadata
    registered-at:  uint,               ;; stacks-block-height at registration
    updated-at:     uint,
    is-revoked:     bool,
    revoked-at:     uint,
    transferable:   bool,
    version-count:  uint
  }
)

;; Per-owner index
(define-map owner-sigil-count
  { owner: principal }
  { count: uint }
)

(define-map owner-sigils
  { owner: principal, index: uint }
  { sigil-id: uint }
)

;; Name uniqueness guard: name -> sigil-id
(define-map name-registry
  { name: (string-ascii 64) }
  { sigil-id: uint }
)

;; Version history for each sigil
(define-map sigil-versions
  { version-id: uint }
  {
    sigil-id:       uint,
    version-number: uint,
    asset-hash:     (string-ascii 64),
    metadata-uri:   (string-ascii 256),
    change-notes:   (string-ascii 256),
    created-at:     uint,
    created-by:     principal
  }
)

;; sigil + version-number -> version-id
(define-map sigil-version-index
  { sigil-id: uint, version-number: uint }
  { version-id: uint }
)

;; Color palette entries for a sigil
(define-map sigil-colors
  { sigil-id: uint, color-index: uint }
  {
    hex-value:   (string-ascii 7),   ;; e.g. "#FF5733"
    color-name:  (string-ascii 32),
    color-role:  (string-ascii 32)   ;; e.g. "primary", "accent", "background"
  }
)

(define-map sigil-color-count
  { sigil-id: uint }
  { count: uint }
)

;; Typography entries for a sigil
(define-map sigil-fonts
  { sigil-id: uint, font-index: uint }
  {
    font-name:  (string-ascii 64),
    font-role:  (string-ascii 32),  ;; e.g. "heading", "body", "display"
    font-uri:   (string-ascii 256)
  }
)

(define-map sigil-font-count
  { sigil-id: uint }
  { count: uint }
)

;; Tags for classification
(define-map sigil-tags
  { sigil-id: uint, tag-index: uint }
  { tag: (string-ascii 32) }
)

(define-map sigil-tag-count
  { sigil-id: uint }
  { count: uint }
)

;; Endorsements: other principals can endorse a sigil's authenticity (once each)
(define-map endorsements
  { sigil-id: uint, endorser: principal }
  {
    endorsed-at: uint,
    note:        (string-ascii 128)
  }
)

(define-map sigil-endorsement-count
  { sigil-id: uint }
  { count: uint }
)

;; Two-step ownership transfer requests
(define-map transfer-requests
  { sigil-id: uint }
  {
    from:         principal,
    to:           principal,
    requested-at: uint
  }
)

;; ============================================================
;; Private Helpers
;; ============================================================

(define-private (is-valid-category (cat uint))
  (or
    (is-eq cat CATEGORY-LOGO)
    (is-eq cat CATEGORY-COLOR)
    (is-eq cat CATEGORY-TYPOGRAPHY)
    (is-eq cat CATEGORY-ICON)
    (is-eq cat CATEGORY-MOTION)
    (is-eq cat CATEGORY-SYSTEM)
  )
)

(define-private (get-owner-count (owner principal))
  (default-to u0
    (get count (map-get? owner-sigil-count { owner: owner }))
  )
)

(define-private (get-color-count (sigil-id uint))
  (default-to u0
    (get count (map-get? sigil-color-count { sigil-id: sigil-id }))
  )
)

(define-private (get-font-count (sigil-id uint))
  (default-to u0
    (get count (map-get? sigil-font-count { sigil-id: sigil-id }))
  )
)

(define-private (get-tag-count (sigil-id uint))
  (default-to u0
    (get count (map-get? sigil-tag-count { sigil-id: sigil-id }))
  )
)

(define-private (get-endorsement-count (sigil-id uint))
  (default-to u0
    (get count (map-get? sigil-endorsement-count { sigil-id: sigil-id }))
  )
)

(define-private (record-owner-sigil (owner principal) (sigil-id uint))
  (let ((idx (get-owner-count owner)))
    (map-set owner-sigils { owner: owner, index: idx } { sigil-id: sigil-id })
    (map-set owner-sigil-count { owner: owner } { count: (+ idx u1) })
  )
)

;; ============================================================
;; Read-Only Functions
;; ============================================================

(define-read-only (get-sigil (sigil-id uint))
  (map-get? sigils { sigil-id: sigil-id })
)

(define-read-only (get-sigil-by-name (name (string-ascii 64)))
  (match (map-get? name-registry { name: name })
    entry (map-get? sigils { sigil-id: (get sigil-id entry) })
    none
  )
)

(define-read-only (get-sigil-id-by-name (name (string-ascii 64)))
  (map-get? name-registry { name: name })
)

(define-read-only (get-version (version-id uint))
  (map-get? sigil-versions { version-id: version-id })
)

(define-read-only (get-sigil-version (sigil-id uint) (version-number uint))
  (match (map-get? sigil-version-index { sigil-id: sigil-id, version-number: version-number })
    idx (map-get? sigil-versions { version-id: (get version-id idx) })
    none
  )
)

(define-read-only (get-color (sigil-id uint) (color-index uint))
  (map-get? sigil-colors { sigil-id: sigil-id, color-index: color-index })
)

(define-read-only (get-font (sigil-id uint) (font-index uint))
  (map-get? sigil-fonts { sigil-id: sigil-id, font-index: font-index })
)

(define-read-only (get-tag (sigil-id uint) (tag-index uint))
  (map-get? sigil-tags { sigil-id: sigil-id, tag-index: tag-index })
)

(define-read-only (get-endorsement (sigil-id uint) (endorser principal))
  (map-get? endorsements { sigil-id: sigil-id, endorser: endorser })
)

(define-read-only (get-transfer-request (sigil-id uint))
  (map-get? transfer-requests { sigil-id: sigil-id })
)

(define-read-only (get-owner-sigil-at-index (owner principal) (index uint))
  (map-get? owner-sigils { owner: owner, index: index })
)

(define-read-only (get-owner-total (owner principal))
  (get-owner-count owner)
)

(define-read-only (get-total-registered)
  (var-get total-registered)
)

(define-read-only (get-total-revoked)
  (var-get total-revoked)
)

(define-read-only (get-next-sigil-id)
  (var-get next-sigil-id)
)

(define-read-only (get-color-count-for (sigil-id uint))
  (get-color-count sigil-id)
)

(define-read-only (get-font-count-for (sigil-id uint))
  (get-font-count sigil-id)
)

(define-read-only (get-tag-count-for (sigil-id uint))
  (get-tag-count sigil-id)
)

(define-read-only (get-endorsement-count-for (sigil-id uint))
  (get-endorsement-count sigil-id)
)

(define-read-only (is-name-taken (name (string-ascii 64)))
  (is-some (map-get? name-registry { name: name }))
)

(define-read-only (get-revoke-status (sigil-id uint))
  (match (map-get? sigils { sigil-id: sigil-id })
    s (get is-revoked s)
    false
  )
)

(define-read-only (sigil-owner (sigil-id uint))
  (match (map-get? sigils { sigil-id: sigil-id })
    s (some (get owner s))
    none
  )
)

;; ============================================================
;; Public Functions
;; ============================================================

;; Register a new sigil (brand identity asset)
(define-public (register-sigil
    (name         (string-ascii 64))
    (description  (string-ascii 256))
    (category     uint)
    (asset-hash   (string-ascii 64))
    (metadata-uri (string-ascii 256))
    (transferable bool)
  )
  (let
    (
      (sigil-id (var-get next-sigil-id))
      (caller   tx-sender)
      (now      stacks-block-height)
    )
    (asserts! (> (len name) u0)            ERR-INVALID-INPUT)
    (asserts! (> (len asset-hash) u0)      ERR-INVALID-INPUT)
    (asserts! (is-valid-category category) ERR-INVALID-INPUT)
    (asserts! (not (is-name-taken name))   ERR-ALREADY-REGISTERED)

    (map-set sigils
      { sigil-id: sigil-id }
      {
        owner:         caller,
        name:          name,
        description:   description,
        category:      category,
        asset-hash:    asset-hash,
        metadata-uri:  metadata-uri,
        registered-at: now,
        updated-at:    now,
        is-revoked:    false,
        revoked-at:    u0,
        transferable:  transferable,
        version-count: u0
      }
    )

    (map-set name-registry { name: name } { sigil-id: sigil-id })
    (record-owner-sigil caller sigil-id)

    (var-set next-sigil-id (+ sigil-id u1))
    (var-set total-registered (+ (var-get total-registered) u1))

    (ok sigil-id)
  )
)

;; Update a sigil's description and metadata URI (non-hash mutable fields)
(define-public (update-sigil-metadata
    (sigil-id     uint)
    (description  (string-ascii 256))
    (metadata-uri (string-ascii 256))
  )
  (let ((caller tx-sender))
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (begin
          (asserts! (is-eq caller (get owner sigil)) ERR-NOT-OWNER)
          (asserts! (not (get is-revoked sigil))     ERR-ALREADY-REVOKED)
          (map-set sigils { sigil-id: sigil-id }
            (merge sigil {
              description:  description,
              metadata-uri: metadata-uri,
              updated-at:   stacks-block-height
            })
          )
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Append a versioned snapshot to a sigil's history
(define-public (add-version
    (sigil-id     uint)
    (asset-hash   (string-ascii 64))
    (metadata-uri (string-ascii 256))
    (change-notes (string-ascii 256))
  )
  (let
    (
      (caller     tx-sender)
      (version-id (var-get next-version-id))
    )
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (let ((version-num (+ (get version-count sigil) u1)))
          (asserts! (is-eq caller (get owner sigil)) ERR-NOT-OWNER)
          (asserts! (not (get is-revoked sigil))     ERR-ALREADY-REVOKED)
          (asserts! (> (len asset-hash) u0)          ERR-INVALID-INPUT)
          (asserts!
            (is-none (map-get? sigil-version-index
              { sigil-id: sigil-id, version-number: version-num }))
            ERR-VERSION-EXISTS
          )

          (map-set sigil-versions
            { version-id: version-id }
            {
              sigil-id:       sigil-id,
              version-number: version-num,
              asset-hash:     asset-hash,
              metadata-uri:   metadata-uri,
              change-notes:   change-notes,
              created-at:     stacks-block-height,
              created-by:     caller
            }
          )
          (map-set sigil-version-index
            { sigil-id: sigil-id, version-number: version-num }
            { version-id: version-id }
          )
          (map-set sigils { sigil-id: sigil-id }
            (merge sigil {
              asset-hash:    asset-hash,
              metadata-uri:  metadata-uri,
              version-count: version-num,
              updated-at:    stacks-block-height
            })
          )

          (var-set next-version-id (+ version-id u1))
          (ok version-id)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Add a color entry to a sigil's palette
(define-public (add-color
    (sigil-id   uint)
    (hex-value  (string-ascii 7))
    (color-name (string-ascii 32))
    (color-role (string-ascii 32))
  )
  (let ((caller tx-sender))
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (let ((idx (get-color-count sigil-id)))
          (asserts! (is-eq caller (get owner sigil)) ERR-NOT-OWNER)
          (asserts! (not (get is-revoked sigil))     ERR-ALREADY-REVOKED)
          (asserts! (> (len hex-value) u0)           ERR-INVALID-INPUT)
          (asserts! (< idx MAX-COLORS)               ERR-INVALID-INPUT)

          (map-set sigil-colors
            { sigil-id: sigil-id, color-index: idx }
            {
              hex-value:  hex-value,
              color-name: color-name,
              color-role: color-role
            }
          )
          (map-set sigil-color-count { sigil-id: sigil-id } { count: (+ idx u1) })
          (ok idx)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Update an existing color entry in a sigil's palette
(define-public (update-color
    (sigil-id    uint)
    (color-index uint)
    (hex-value   (string-ascii 7))
    (color-name  (string-ascii 32))
    (color-role  (string-ascii 32))
  )
  (let ((caller tx-sender))
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (begin
          (asserts! (is-eq caller (get owner sigil))           ERR-NOT-OWNER)
          (asserts! (not (get is-revoked sigil))               ERR-ALREADY-REVOKED)
          (asserts! (< color-index (get-color-count sigil-id)) ERR-NOT-FOUND)
          (asserts! (> (len hex-value) u0)                     ERR-INVALID-INPUT)

          (map-set sigil-colors
            { sigil-id: sigil-id, color-index: color-index }
            {
              hex-value:  hex-value,
              color-name: color-name,
              color-role: color-role
            }
          )
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Add a typography / font entry to a sigil
(define-public (add-font
    (sigil-id  uint)
    (font-name (string-ascii 64))
    (font-role (string-ascii 32))
    (font-uri  (string-ascii 256))
  )
  (let ((caller tx-sender))
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (let ((idx (get-font-count sigil-id)))
          (asserts! (is-eq caller (get owner sigil)) ERR-NOT-OWNER)
          (asserts! (not (get is-revoked sigil))     ERR-ALREADY-REVOKED)
          (asserts! (> (len font-name) u0)           ERR-INVALID-INPUT)
          (asserts! (< idx MAX-FONTS)                ERR-INVALID-INPUT)

          (map-set sigil-fonts
            { sigil-id: sigil-id, font-index: idx }
            {
              font-name: font-name,
              font-role: font-role,
              font-uri:  font-uri
            }
          )
          (map-set sigil-font-count { sigil-id: sigil-id } { count: (+ idx u1) })
          (ok idx)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Add a tag to a sigil for classification / searchability
(define-public (add-tag
    (sigil-id uint)
    (tag      (string-ascii 32))
  )
  (let ((caller tx-sender))
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (let ((idx (get-tag-count sigil-id)))
          (asserts! (is-eq caller (get owner sigil)) ERR-NOT-OWNER)
          (asserts! (not (get is-revoked sigil))     ERR-ALREADY-REVOKED)
          (asserts! (> (len tag) u0)                 ERR-INVALID-INPUT)
          (asserts! (< idx MAX-TAGS)                 ERR-INVALID-INPUT)

          (map-set sigil-tags
            { sigil-id: sigil-id, tag-index: idx }
            { tag: tag }
          )
          (map-set sigil-tag-count { sigil-id: sigil-id } { count: (+ idx u1) })
          (ok idx)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Endorse a sigil -- any principal may endorse once per sigil
(define-public (endorse-sigil
    (sigil-id uint)
    (note     (string-ascii 128))
  )
  (let ((caller tx-sender))
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (begin
          (asserts! (not (get is-revoked sigil)) ERR-ALREADY-REVOKED)
          (asserts!
            (is-none (map-get? endorsements
              { sigil-id: sigil-id, endorser: caller }))
            ERR-ENDORSEMENT-EXISTS
          )
          (map-set endorsements
            { sigil-id: sigil-id, endorser: caller }
            {
              endorsed-at: stacks-block-height,
              note:        note
            }
          )
          (let ((cnt (get-endorsement-count sigil-id)))
            (map-set sigil-endorsement-count
              { sigil-id: sigil-id }
              { count: (+ cnt u1) }
            )
          )
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Initiate a two-step ownership transfer (owner proposes)
(define-public (request-transfer
    (sigil-id uint)
    (to       principal)
  )
  (let ((caller tx-sender))
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (begin
          (asserts! (is-eq caller (get owner sigil)) ERR-NOT-OWNER)
          (asserts! (not (get is-revoked sigil))     ERR-ALREADY-REVOKED)
          (asserts! (get transferable sigil)         ERR-TRANSFER-BLOCKED)
          (asserts! (not (is-eq caller to))          ERR-INVALID-INPUT)

          (map-set transfer-requests
            { sigil-id: sigil-id }
            {
              from:         caller,
              to:           to,
              requested-at: stacks-block-height
            }
          )
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Accept a pending transfer (recipient confirms)
(define-public (accept-transfer (sigil-id uint))
  (let ((caller tx-sender))
    (match (map-get? transfer-requests { sigil-id: sigil-id })
      req
        (begin
          (asserts! (is-eq caller (get to req)) ERR-NOT-AUTHORIZED)
          (match (map-get? sigils { sigil-id: sigil-id })
            sigil
              (begin
                (asserts! (not (get is-revoked sigil)) ERR-ALREADY-REVOKED)
                (map-set sigils { sigil-id: sigil-id }
                  (merge sigil {
                    owner:      caller,
                    updated-at: stacks-block-height
                  })
                )
                (record-owner-sigil caller sigil-id)
                (map-delete transfer-requests { sigil-id: sigil-id })
                (ok true)
              )
            ERR-NOT-FOUND
          )
        )
      ERR-NOT-FOUND
    )
  )
)

;; Cancel a pending transfer (only the originating owner may cancel)
(define-public (cancel-transfer (sigil-id uint))
  (let ((caller tx-sender))
    (match (map-get? transfer-requests { sigil-id: sigil-id })
      req
        (begin
          (asserts! (is-eq caller (get from req)) ERR-NOT-AUTHORIZED)
          (map-delete transfer-requests { sigil-id: sigil-id })
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Permanently revoke a sigil (owner-only, irreversible)
(define-public (revoke-sigil (sigil-id uint))
  (let ((caller tx-sender))
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (begin
          (asserts! (is-eq caller (get owner sigil)) ERR-NOT-OWNER)
          (asserts! (not (get is-revoked sigil))     ERR-ALREADY-REVOKED)

          (map-set sigils { sigil-id: sigil-id }
            (merge sigil {
              is-revoked: true,
              revoked-at: stacks-block-height,
              updated-at: stacks-block-height
            })
          )
          (map-delete transfer-requests { sigil-id: sigil-id })
          (var-set total-revoked (+ (var-get total-revoked) u1))
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Admin: toggle transferability on any sigil (contract owner only)
(define-public (admin-set-transferable
    (sigil-id     uint)
    (transferable bool)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (match (map-get? sigils { sigil-id: sigil-id })
      sigil
        (begin
          (map-set sigils { sigil-id: sigil-id }
            (merge sigil { transferable: transferable })
          )
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)
