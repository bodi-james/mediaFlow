;; title: mediaFlow
;; version: 1.0.0
;; summary: Content ownership and monetization platform for social media creators
;; description: Mints content ownership tokens (NFTs) for social media posts,
;;              allowing creators to manage monetization rights and govern access to content derivatives.

;; traits
;; Note: NFT trait implementation can be added when deployed to mainnet
;; (impl-trait 'SP2PABAF9FTAJYNFZH93XENAJ8FVY99RRM50D2JG9.nft-trait.nft-trait)

;; token definitions
(define-non-fungible-token content-token uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-exists (err u102))
(define-constant err-token-not-found (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-price (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-already-licensed (err u107))
(define-constant err-not-for-sale (err u108))

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var platform-fee-percent uint u5) ;; 5% platform fee

;; data maps
;; Store content metadata
(define-map content-metadata
    uint
    {
        creator: principal,
        content-uri: (string-ascii 256),
        content-hash: (buff 32),
        created-at: uint,
        monetization-enabled: bool,
        derivative-rights-enabled: bool
    }
)

;; Track monetization settings
(define-map monetization-settings
    uint
    {
        price: uint,
        for-sale: bool,
        royalty-percent: uint  ;; Royalty for secondary sales
    }
)

;; Track derivative licenses
(define-map derivative-licenses
    {token-id: uint, licensee: principal}
    {
        granted-at: uint,
        license-type: (string-ascii 50),
        active: bool
    }
)

;; Track content access rights
(define-map access-rights
    {token-id: uint, user: principal}
    {
        can-view: bool,
        can-derive: bool,
        expires-at: (optional uint)
    }
)

;; Revenue tracking
(define-map creator-earnings principal uint)

;; public functions

;; Mint a new content ownership token
(define-public (mint-content (content-uri (string-ascii 256)) (content-hash (buff 32)))
    (let
        (
            (token-id (+ (var-get last-token-id) u1))
        )
        (asserts! (is-none (nft-get-owner? content-token token-id)) err-token-exists)

        ;; Mint the NFT
        (try! (nft-mint? content-token token-id tx-sender))

        ;; Store metadata
        (map-set content-metadata token-id {
            creator: tx-sender,
            content-uri: content-uri,
            content-hash: content-hash,
            created-at: stacks-block-height,
            monetization-enabled: false,
            derivative-rights-enabled: false
        })

        ;; Initialize monetization settings
        (map-set monetization-settings token-id {
            price: u0,
            for-sale: false,
            royalty-percent: u10  ;; Default 10% royalty
        })

        ;; Update last token ID
        (var-set last-token-id token-id)

        (ok token-id)
    )
)

;; Enable monetization for a content token
(define-public (enable-monetization (token-id uint) (price uint) (royalty-percent uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? content-token token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
        (asserts! (> price u0) err-invalid-price)
        (asserts! (<= royalty-percent u50) err-invalid-price) ;; Max 50% royalty

        ;; Update metadata
        (map-set content-metadata token-id
            (merge (unwrap! (map-get? content-metadata token-id) err-token-not-found)
                   {monetization-enabled: true}))

        ;; Set price and royalty
        (map-set monetization-settings token-id {
            price: price,
            for-sale: true,
            royalty-percent: royalty-percent
        })

        (ok true)
    )
)

;; Purchase content ownership
(define-public (purchase-content (token-id uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? content-token token-id) err-token-not-found))
            (settings (unwrap! (map-get? monetization-settings token-id) err-token-not-found))
            (price (get price settings))
            (platform-fee (/ (* price (var-get platform-fee-percent)) u100))
            (seller-amount (- price platform-fee))
        )
        (asserts! (get for-sale settings) err-not-for-sale)
        (asserts! (not (is-eq tx-sender token-owner)) err-not-token-owner)

        ;; Transfer payment to seller
        (try! (stx-transfer? seller-amount tx-sender token-owner))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Transfer NFT to buyer
        (try! (nft-transfer? content-token token-id token-owner tx-sender))

        ;; Update seller earnings
        (map-set creator-earnings token-owner
            (+ (default-to u0 (map-get? creator-earnings token-owner)) seller-amount))

        ;; Mark as not for sale
        (map-set monetization-settings token-id
            (merge settings {for-sale: false}))

        (ok true)
    )
)

;; Grant derivative license
(define-public (grant-derivative-license (token-id uint) (licensee principal) (license-type (string-ascii 50)))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? content-token token-id) err-token-not-found))
            (metadata (unwrap! (map-get? content-metadata token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
        (asserts! (get derivative-rights-enabled metadata) err-unauthorized)

        ;; Grant license
        (map-set derivative-licenses {token-id: token-id, licensee: licensee} {
            granted-at: stacks-block-height,
            license-type: license-type,
            active: true
        })

        ;; Grant derivative access rights
        (map-set access-rights {token-id: token-id, user: licensee} {
            can-view: true,
            can-derive: true,
            expires-at: none
        })

        (ok true)
    )
)

;; Revoke derivative license
(define-public (revoke-derivative-license (token-id uint) (licensee principal))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? content-token token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)

        ;; Revoke license
        (map-set derivative-licenses {token-id: token-id, licensee: licensee}
            (merge (unwrap! (map-get? derivative-licenses {token-id: token-id, licensee: licensee}) err-token-not-found)
                   {active: false}))

        ;; Update access rights
        (map-set access-rights {token-id: token-id, user: licensee}
            {can-view: true, can-derive: false, expires-at: none})

        (ok true)
    )
)

;; Enable derivative rights for content
(define-public (enable-derivative-rights (token-id uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? content-token token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)

        (map-set content-metadata token-id
            (merge (unwrap! (map-get? content-metadata token-id) err-token-not-found)
                   {derivative-rights-enabled: true}))

        (ok true)
    )
)

;; Grant temporary access rights
(define-public (grant-access (token-id uint) (user principal) (can-derive bool) (duration (optional uint)))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? content-token token-id) err-token-not-found))
            (expires-at (match duration
                d (some (+ stacks-block-height d))
                none))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)

        (map-set access-rights {token-id: token-id, user: user} {
            can-view: true,
            can-derive: can-derive,
            expires-at: expires-at
        })

        (ok true)
    )
)

;; Update content price
(define-public (update-price (token-id uint) (new-price uint) (for-sale bool))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? content-token token-id) err-token-not-found))
            (settings (unwrap! (map-get? monetization-settings token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)

        (map-set monetization-settings token-id
            (merge settings {price: new-price, for-sale: for-sale}))

        (ok true)
    )
)

;; Transfer content token
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-token-owner)
        (try! (nft-transfer? content-token token-id sender recipient))
        (ok true)
    )
)

;; Update platform fee (contract owner only)
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u20) err-invalid-price) ;; Max 20% fee
        (var-set platform-fee-percent new-fee)
        (ok true)
    )
)

;; read only functions

;; Get token URI
(define-read-only (get-token-uri (token-id uint))
    (ok (some (get content-uri (unwrap! (map-get? content-metadata token-id) err-token-not-found))))
)

;; Get content owner
(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? content-token token-id))
)

;; Get last token ID
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

;; Get content metadata
(define-read-only (get-content-metadata (token-id uint))
    (ok (map-get? content-metadata token-id))
)

;; Get monetization settings
(define-read-only (get-monetization-settings (token-id uint))
    (ok (map-get? monetization-settings token-id))
)

;; Check if user has derivative license
(define-read-only (has-derivative-license (token-id uint) (user principal))
    (ok (default-to false
        (get active (map-get? derivative-licenses {token-id: token-id, licensee: user}))))
)

;; Get access rights for user
(define-read-only (get-access-rights (token-id uint) (user principal))
    (let
        (
            (rights (map-get? access-rights {token-id: token-id, user: user}))
        )
        (ok rights)
    )
)

;; Check if access is valid (not expired)
(define-read-only (is-access-valid (token-id uint) (user principal))
    (let
        (
            (rights (map-get? access-rights {token-id: token-id, user: user}))
        )
        (ok (match rights
            r (match (get expires-at r)
                exp (<= stacks-block-height exp)
                true)
            false))
    )
)

;; Get creator earnings
(define-read-only (get-creator-earnings (creator principal))
    (ok (default-to u0 (map-get? creator-earnings creator)))
)

;; Get platform fee
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percent))
)

;; private functions
;; (None needed for this implementation)
