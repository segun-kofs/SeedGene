;; title: SeedGene
;; version: 1.0.0
;; summary: Tokenized agricultural seed batches with genetic verification
;; description: A smart contract that tokenizes agricultural seed batches with
;;              on-chain genetic verification data and verifiable origin metadata.

;; traits
;;

;; token definitions
;; Define a non-fungible token for seed batch certificates
(define-non-fungible-token seed-batch-nft uint)

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_BATCH_NOT_FOUND (err u101))
(define-constant ERR_BATCH_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_GENETIC_HASH (err u103))
(define-constant ERR_INVALID_BATCH_ID (err u104))
(define-constant ERR_NOT_BATCH_OWNER (err u105))
(define-constant ERR_BATCH_ALREADY_VERIFIED (err u106))
(define-constant ERR_NOT_VERIFIER (err u107))
(define-constant ERR_TRANSFER_FAILED (err u108))

;; data vars
(define-data-var batch-id-nonce uint u0)
(define-data-var contract-paused bool false)

;; data maps
;; Main seed batch data storage
(define-map seed-batches
    uint  ;; batch-id
    {
        owner: principal,
        seed-variety: (string-ascii 64),
        genetic-hash: (buff 32),
        origin-location: (string-ascii 128),
        harvest-date: uint,
        quantity-kg: uint,
        is-verified: bool,
        verified-by: (optional principal),
        verification-date: (optional uint),
        created-at: uint,
        metadata-uri: (optional (string-ascii 256))
    }
)

;; Authorized verifiers who can verify genetic data
(define-map authorized-verifiers principal bool)

;; Batch ownership history for traceability
(define-map batch-transfer-history
    { batch-id: uint, transfer-index: uint }
    {
        from: principal,
        to: principal,
        transferred-at: uint
    }
)

;; Track number of transfers per batch
(define-map batch-transfer-count uint uint)

;; Genetic verification records
(define-map genetic-verification-records
    uint  ;; batch-id
    {
        verification-method: (string-ascii 64),
        lab-id: (string-ascii 64),
        test-results-hash: (buff 32),
        verified-at: uint
    }
)

;; public functions

;; Register a new seed batch
(define-public (register-seed-batch
    (seed-variety (string-ascii 64))
    (genetic-hash (buff 32))
    (origin-location (string-ascii 128))
    (harvest-date uint)
    (quantity-kg uint)
    (metadata-uri (optional (string-ascii 256))))
    (let
        (
            (new-batch-id (+ (var-get batch-id-nonce) u1))
            (caller tx-sender)
        )
        ;; Validate genetic hash is not empty
        (asserts! (> (len genetic-hash) u0) ERR_INVALID_GENETIC_HASH)

        ;; Create the batch record
        (map-set seed-batches new-batch-id
            {
                owner: caller,
                seed-variety: seed-variety,
                genetic-hash: genetic-hash,
                origin-location: origin-location,
                harvest-date: harvest-date,
                quantity-kg: quantity-kg,
                is-verified: false,
                verified-by: none,
                verification-date: none,
                created-at: stacks-block-height,
                metadata-uri: metadata-uri
            }
        )

        ;; Mint NFT certificate
        (try! (nft-mint? seed-batch-nft new-batch-id caller))

        ;; Initialize transfer count
        (map-set batch-transfer-count new-batch-id u0)

        ;; Update nonce
        (var-set batch-id-nonce new-batch-id)

        (ok new-batch-id)
    )
)

;; Transfer seed batch ownership
(define-public (transfer-batch (batch-id uint) (new-owner principal))
    (let
        (
            (batch (unwrap! (map-get? seed-batches batch-id) ERR_BATCH_NOT_FOUND))
            (current-owner (get owner batch))
            (current-transfer-count (default-to u0 (map-get? batch-transfer-count batch-id)))
        )
        ;; Verify caller is the owner
        (asserts! (is-eq tx-sender current-owner) ERR_NOT_BATCH_OWNER)

        ;; Transfer the NFT
        (try! (nft-transfer? seed-batch-nft batch-id current-owner new-owner))

        ;; Update batch ownership
        (map-set seed-batches batch-id
            (merge batch { owner: new-owner })
        )

        ;; Record transfer history
        (map-set batch-transfer-history
            { batch-id: batch-id, transfer-index: current-transfer-count }
            {
                from: current-owner,
                to: new-owner,
                transferred-at: stacks-block-height
            }
        )

        ;; Increment transfer count
        (map-set batch-transfer-count batch-id (+ current-transfer-count u1))

        (ok true)
    )
)

;; Add an authorized verifier (only contract owner)
(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set authorized-verifiers verifier true)
        (ok true)
    )
)

;; Remove an authorized verifier (only contract owner)
(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-delete authorized-verifiers verifier)
        (ok true)
    )
)

;; Verify genetic data for a seed batch (only authorized verifiers)
(define-public (verify-genetic-data
    (batch-id uint)
    (verification-method (string-ascii 64))
    (lab-id (string-ascii 64))
    (test-results-hash (buff 32)))
    (let
        (
            (batch (unwrap! (map-get? seed-batches batch-id) ERR_BATCH_NOT_FOUND))
            (caller tx-sender)
        )
        ;; Check if caller is an authorized verifier
        (asserts! (default-to false (map-get? authorized-verifiers caller)) ERR_NOT_VERIFIER)

        ;; Check if batch is not already verified
        (asserts! (not (get is-verified batch)) ERR_BATCH_ALREADY_VERIFIED)

        ;; Update batch verification status
        (map-set seed-batches batch-id
            (merge batch {
                is-verified: true,
                verified-by: (some caller),
                verification-date: (some stacks-block-height)
            })
        )

        ;; Store verification record
        (map-set genetic-verification-records batch-id
            {
                verification-method: verification-method,
                lab-id: lab-id,
                test-results-hash: test-results-hash,
                verified-at: stacks-block-height
            }
        )

        (ok true)
    )
)

;; Update metadata URI (only batch owner)
(define-public (update-metadata-uri (batch-id uint) (new-uri (string-ascii 256)))
    (let
        (
            (batch (unwrap! (map-get? seed-batches batch-id) ERR_BATCH_NOT_FOUND))
        )
        ;; Verify caller is the owner
        (asserts! (is-eq tx-sender (get owner batch)) ERR_NOT_BATCH_OWNER)

        ;; Update metadata URI
        (map-set seed-batches batch-id
            (merge batch { metadata-uri: (some new-uri) })
        )

        (ok true)
    )
)

;; read only functions

;; Get seed batch details
(define-read-only (get-seed-batch (batch-id uint))
    (map-get? seed-batches batch-id)
)

;; Get batch owner
(define-read-only (get-batch-owner (batch-id uint))
    (match (map-get? seed-batches batch-id)
        batch (ok (get owner batch))
        ERR_BATCH_NOT_FOUND
    )
)

;; Check if a batch is verified
(define-read-only (is-batch-verified (batch-id uint))
    (match (map-get? seed-batches batch-id)
        batch (ok (get is-verified batch))
        ERR_BATCH_NOT_FOUND
    )
)

;; Get genetic verification record
(define-read-only (get-verification-record (batch-id uint))
    (map-get? genetic-verification-records batch-id)
)

;; Check if principal is an authorized verifier
(define-read-only (is-verifier (address principal))
    (default-to false (map-get? authorized-verifiers address))
)

;; Get total number of registered batches
(define-read-only (get-total-batches)
    (var-get batch-id-nonce)
)

;; Get transfer history for a batch at a specific index
(define-read-only (get-transfer-record (batch-id uint) (transfer-index uint))
    (map-get? batch-transfer-history { batch-id: batch-id, transfer-index: transfer-index })
)

;; Get total transfer count for a batch
(define-read-only (get-transfer-count (batch-id uint))
    (default-to u0 (map-get? batch-transfer-count batch-id))
)

;; Verify genetic hash matches stored hash
(define-read-only (verify-genetic-hash (batch-id uint) (hash-to-verify (buff 32)))
    (match (map-get? seed-batches batch-id)
        batch (ok (is-eq (get genetic-hash batch) hash-to-verify))
        ERR_BATCH_NOT_FOUND
    )
)

;; Get batch by NFT token ID (same as batch-id in this implementation)
(define-read-only (get-batch-by-token-id (token-id uint))
    (map-get? seed-batches token-id)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    CONTRACT_OWNER
)

;; private functions
;;
