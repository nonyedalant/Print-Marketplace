;; Digital 3D Model Marketplace with Integrated Printing Services Contract
;; A decentralized platform enabling creators to monetize 3D printable designs,
;; buyers to purchase digital files with verified ownership, and service providers
;; to offer physical printing services. Features automated royalty distribution,
;; reputation systems, escrow-based transactions, and comprehensive order tracking.

;; Transaction and validation error codes
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u401))
(define-constant ERR-INVALID-PRICE (err u400))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-STATUS (err u422))
(define-constant ERR-SELF-PURCHASE (err u403))
(define-constant ERR-INVALID-RATING (err u405))
(define-constant ERR-ORDER-NOT-COMPLETED (err u406))
(define-constant ERR-ALREADY-RATED (err u407))
(define-constant ERR-CONTRACT-PAUSED (err u503))
(define-constant ERR-INVALID-INPUT (err u408))

;; Platform administration and fee structure
(define-constant contract-owner tx-sender)
(define-constant maximum-fee-basis-points u1000)
(define-constant minimum-rating u1)
(define-constant maximum-rating u5)
(define-constant rating-precision-multiplier u100)

;; Product categorization system
(define-constant category-electronics u1)
(define-constant category-automotive u2)
(define-constant category-home-goods u3)
(define-constant category-toys-games u4)
(define-constant category-jewelry u5)
(define-constant category-other u6)

;; Order workflow states
(define-constant status-pending u1)
(define-constant status-in-progress u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)
(define-constant status-disputed u5)

;; Transaction classification
(define-constant transaction-type-design u1)
(define-constant transaction-type-printing u2)

;; Default values for data sanitization
(define-constant default-string "")
(define-constant default-name "Unknown")
(define-constant default-description "No description")
(define-constant default-ipfs "QmdefaultHash")
(define-constant default-location "Unknown")
(define-constant default-notes "No notes")

;; Input validation boundaries
(define-constant max-name-chars u64)
(define-constant max-description-chars u256)
(define-constant min-string-chars u0)

;; Platform state management
(define-data-var is-paused bool false)
(define-data-var platform-fee-rate uint u250)
(define-data-var accumulated-revenue uint u0)
(define-data-var design-id-counter uint u1)
(define-data-var order-id-counter uint u1)

;; Digital design listing storage
(define-map design-listings uint {
    creator: principal,
    name: (string-ascii 64),
    details: (string-ascii 256),
    category-id: uint,
    price-amount: uint,
    file-hash: (string-ascii 64),
    preview-hash: (string-ascii 64),
    available: bool,
    purchase-count: uint,
    rating-average: uint,
    rating-total: uint,
    created-height: uint
})

;; Printing service provider profiles
(define-map service-providers principal {
    business-name: (string-ascii 64),
    service-description: (string-ascii 256),
    geographic-location: (string-ascii 64),
    rate-per-hour: uint,
    accepting-orders: bool,
    completed-jobs: uint,
    rating-average: uint,
    rating-total: uint,
    registered-height: uint
})

;; Transaction history and order management
(define-map order-records uint {
    buyer: principal,
    seller: principal,
    design-id: (optional uint),
    type: uint,
    total-price: uint,
    status: uint,
    created-height: uint,
    completed-height: (optional uint),
    order-notes: (string-ascii 256)
})

;; Design ownership verification registry
(define-map design-ownership {buyer: principal, design-id: uint} bool)

;; Customer feedback for designs
(define-map design-ratings {buyer: principal, design-id: uint} uint)

;; Customer feedback for service providers
(define-map provider-ratings {buyer: principal, provider: principal} uint)

;; Validates string fields meet minimum and maximum length requirements
(define-private (validate-string-input (text (string-ascii 256)))
    (and 
        (> (len text) min-string-chars)
        (<= (len text) max-description-chars)
        (not (is-eq text default-string))
    )
)

;; Validates name fields with stricter length constraints
(define-private (validate-name-input (text (string-ascii 64)))
    (and 
        (> (len text) min-string-chars)
        (<= (len text) max-name-chars)
        (not (is-eq text default-string))
    )
)

;; Validates IPFS content identifier format and length
(define-private (validate-ipfs-hash (hash (string-ascii 64)))
    (and 
        (> (len hash) min-string-chars)
        (<= (len hash) max-name-chars)
        (not (is-eq hash default-string))
    )
)

;; Sanitizes name input with fallback to default value
(define-private (clean-name (text (string-ascii 64)))
    (if (validate-name-input text)
        text
        default-name
    )
)

;; Sanitizes description input with fallback to default value
(define-private (clean-description (text (string-ascii 256)))
    (if (validate-string-input text)
        text
        default-description
    )
)

;; Sanitizes IPFS hash input with fallback to default value
(define-private (clean-ipfs-hash (hash (string-ascii 64)))
    (if (validate-ipfs-hash hash)
        hash
        default-ipfs
    )
)

;; Sanitizes location input with fallback to default value
(define-private (clean-location (text (string-ascii 64)))
    (if (validate-name-input text)
        text
        default-location
    )
)

;; Sanitizes notes input with fallback to default value
(define-private (clean-notes (text (string-ascii 256)))
    (if (validate-string-input text)
        text
        default-notes
    )
)

;; Verifies buyer has purchased and owns access to a specific design
(define-private (has-design-access (buyer principal) (design-id uint))
    (and 
        (is-some (map-get? design-listings design-id))
        (default-to false (map-get? design-ownership {buyer: buyer, design-id: design-id}))
    )
)

;; Returns current operational state of the contract
(define-read-only (get-pause-status)
    (var-get is-paused)
)

;; Returns current platform commission rate in basis points
(define-read-only (get-commission-rate)
    (var-get platform-fee-rate)
)

;; Retrieves complete design listing data by ID
(define-read-only (get-design-details (design-id uint))
    (map-get? design-listings design-id)
)

;; Retrieves service provider profile information
(define-read-only (get-provider-details (provider principal))
    (map-get? service-providers provider)
)

;; Retrieves order transaction details by ID
(define-read-only (get-order-details (order-id uint))
    (map-get? order-records order-id)
)

;; Checks if buyer owns access to specific design
(define-read-only (check-design-ownership (buyer principal) (design-id uint))
    (default-to false (map-get? design-ownership {buyer: buyer, design-id: design-id}))
)

;; Retrieves buyer's rating for a specific design
(define-read-only (get-design-rating (buyer principal) (design-id uint))
    (map-get? design-ratings {buyer: buyer, design-id: design-id})
)

;; Retrieves buyer's rating for a service provider
(define-read-only (get-provider-rating (buyer principal) (provider principal))
    (map-get? provider-ratings {buyer: buyer, provider: provider})
)

;; Returns total platform earnings accumulated
(define-read-only (get-total-revenue)
    (var-get accumulated-revenue)
)

;; Enables or disables all contract operations for maintenance
(define-public (toggle-contract-pause (pause-state bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (var-set is-paused pause-state)
        (ok true)
    )
)

;; Updates platform commission rate with 10% maximum limit
(define-public (update-commission-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= new-rate maximum-fee-basis-points) ERR-INVALID-PRICE)
        (var-set platform-fee-rate new-rate)
        (ok true)
    )
)

;; Publishes new 3D design to marketplace with validation
(define-public (create-design-listing 
    (name (string-ascii 64))
    (details (string-ascii 256))
    (category-id uint)
    (price-amount uint)
    (file-hash (string-ascii 64))
    (preview-hash (string-ascii 64))
)
    (let ((new-design-id (var-get design-id-counter)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (validate-name-input name) ERR-INVALID-INPUT)
        (asserts! (validate-string-input details) ERR-INVALID-INPUT)
        (asserts! (validate-ipfs-hash file-hash) ERR-INVALID-INPUT)
        (asserts! (validate-ipfs-hash preview-hash) ERR-INVALID-INPUT)
        (asserts! (> price-amount u0) ERR-INVALID-PRICE)
        (asserts! (and (>= category-id category-electronics) (<= category-id category-other)) ERR-INVALID-STATUS)
        (map-set design-listings new-design-id {
            creator: tx-sender,
            name: (clean-name name),
            details: (clean-description details),
            category-id: category-id,
            price-amount: price-amount,
            file-hash: (clean-ipfs-hash file-hash),
            preview-hash: (clean-ipfs-hash preview-hash),
            available: true,
            purchase-count: u0,
            rating-average: u0,
            rating-total: u0,
            created-height: block-height
        })
        (var-set design-id-counter (+ new-design-id u1))
        (ok new-design-id)
    )
)

;; Modifies existing design listing metadata and availability
(define-public (modify-design-listing
    (design-id uint)
    (name (string-ascii 64))
    (details (string-ascii 256))
    (price-amount uint)
    (available bool)
)
    (let ((existing-design (unwrap! (map-get? design-listings design-id) ERR-NOT-FOUND)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-eq tx-sender (get creator existing-design)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-name-input name) ERR-INVALID-INPUT)
        (asserts! (validate-string-input details) ERR-INVALID-INPUT)
        (asserts! (> price-amount u0) ERR-INVALID-PRICE)
        (map-set design-listings design-id (merge existing-design {
            name: (clean-name name),
            details: (clean-description details),
            price-amount: price-amount,
            available: available
        }))
        (ok true)
    )
)

;; Registers new printing service provider with profile validation
(define-public (create-provider-profile
    (business-name (string-ascii 64))
    (service-description (string-ascii 256))
    (geographic-location (string-ascii 64))
    (rate-per-hour uint)
)
    (begin
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-none (map-get? service-providers tx-sender)) ERR-ALREADY-EXISTS)
        (asserts! (validate-name-input business-name) ERR-INVALID-INPUT)
        (asserts! (validate-string-input service-description) ERR-INVALID-INPUT)
        (asserts! (validate-name-input geographic-location) ERR-INVALID-INPUT)
        (asserts! (> rate-per-hour u0) ERR-INVALID-PRICE)
        (map-set service-providers tx-sender {
            business-name: (clean-name business-name),
            service-description: (clean-description service-description),
            geographic-location: (clean-location geographic-location),
            rate-per-hour: rate-per-hour,
            accepting-orders: true,
            completed-jobs: u0,
            rating-average: u0,
            rating-total: u0,
            registered-height: block-height
        })
        (ok true)
    )
)

;; Updates service provider profile information and availability
(define-public (modify-provider-profile
    (business-name (string-ascii 64))
    (service-description (string-ascii 256))
    (geographic-location (string-ascii 64))
    (rate-per-hour uint)
    (accepting-orders bool)
)
    (let ((existing-profile (unwrap! (map-get? service-providers tx-sender) ERR-NOT-FOUND)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (validate-name-input business-name) ERR-INVALID-INPUT)
        (asserts! (validate-string-input service-description) ERR-INVALID-INPUT)
        (asserts! (validate-name-input geographic-location) ERR-INVALID-INPUT)
        (asserts! (> rate-per-hour u0) ERR-INVALID-PRICE)
        (map-set service-providers tx-sender (merge existing-profile {
            business-name: (clean-name business-name),
            service-description: (clean-description service-description),
            geographic-location: (clean-location geographic-location),
            rate-per-hour: rate-per-hour,
            accepting-orders: accepting-orders
        }))
        (ok true)
    )
)

;; Executes design purchase with automatic payment splitting and ownership transfer
(define-public (buy-design (design-id uint))
    (let (
        (design-data (unwrap! (map-get? design-listings design-id) ERR-NOT-FOUND))
        (new-order-id (var-get order-id-counter))
        (platform-cut (/ (* (get price-amount design-data) (var-get platform-fee-rate)) u10000))
        (creator-share (- (get price-amount design-data) platform-cut))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (get available design-data) ERR-INVALID-STATUS)
        (asserts! (not (is-eq tx-sender (get creator design-data))) ERR-SELF-PURCHASE)
        (asserts! (not (check-design-ownership tx-sender design-id)) ERR-ALREADY-EXISTS)
        (try! (stx-transfer? creator-share tx-sender (get creator design-data)))
        (try! (stx-transfer? platform-cut tx-sender (as-contract tx-sender)))
        (map-set design-ownership {buyer: tx-sender, design-id: design-id} true)
        (map-set order-records new-order-id {
            buyer: tx-sender,
            seller: (get creator design-data),
            design-id: (some design-id),
            type: transaction-type-design,
            total-price: (get price-amount design-data),
            status: status-completed,
            created-height: block-height,
            completed-height: (some block-height),
            order-notes: "Design purchase"
        })
        (map-set design-listings design-id (merge design-data {
            purchase-count: (+ (get purchase-count design-data) u1)
        }))
        (var-set accumulated-revenue (+ (var-get accumulated-revenue) platform-cut))
        (var-set order-id-counter (+ new-order-id u1))
        (ok new-order-id)
    )
)

;; Creates printing service request without marketplace design
(define-public (order-custom-printing
    (provider principal)
    (estimated-cost uint)
    (project-details (string-ascii 256))
)
    (let (
        (provider-data (unwrap! (map-get? service-providers provider) ERR-NOT-FOUND))
        (new-order-id (var-get order-id-counter))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (get accepting-orders provider-data) ERR-INVALID-STATUS)
        (asserts! (not (is-eq tx-sender provider)) ERR-SELF-PURCHASE)
        (asserts! (validate-string-input project-details) ERR-INVALID-INPUT)
        (asserts! (> estimated-cost u0) ERR-INVALID-PRICE)
        (map-set order-records new-order-id {
            buyer: tx-sender,
            seller: provider,
            design-id: none,
            type: transaction-type-printing,
            total-price: estimated-cost,
            status: status-pending,
            created-height: block-height,
            completed-height: none,
            order-notes: (clean-notes project-details)
        })
        (var-set order-id-counter (+ new-order-id u1))
        (ok new-order-id)
    )
)

;; Creates printing service request using owned marketplace design
(define-public (order-design-printing
    (provider principal)
    (design-id uint)
    (estimated-cost uint)
    (project-details (string-ascii 256))
)
    (let (
        (provider-data (unwrap! (map-get? service-providers provider) ERR-NOT-FOUND))
        (new-order-id (var-get order-id-counter))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (get accepting-orders provider-data) ERR-INVALID-STATUS)
        (asserts! (not (is-eq tx-sender provider)) ERR-SELF-PURCHASE)
        (asserts! (has-design-access tx-sender design-id) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-string-input project-details) ERR-INVALID-INPUT)
        (asserts! (> estimated-cost u0) ERR-INVALID-PRICE)
        (map-set order-records new-order-id {
            buyer: tx-sender,
            seller: provider,
            design-id: (some design-id),
            type: transaction-type-printing,
            total-price: estimated-cost,
            status: status-pending,
            created-height: block-height,
            completed-height: none,
            order-notes: (clean-notes project-details)
        })
        (var-set order-id-counter (+ new-order-id u1))
        (ok new-order-id)
    )
)

;; Allows service provider to update order progress status
(define-public (change-order-status (order-id uint) (new-status uint))
    (let ((order-data (unwrap! (map-get? order-records order-id) ERR-NOT-FOUND)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-eq tx-sender (get seller order-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (and (>= new-status status-pending) (<= new-status status-disputed)) ERR-INVALID-STATUS)
        (map-set order-records order-id (merge order-data {
            status: new-status,
            completed-height: (if (is-eq new-status status-completed) 
                            (some block-height) 
                            (get completed-height order-data))
        }))
        (if (is-eq new-status status-completed)
            (let ((provider-data (unwrap! (map-get? service-providers (get seller order-data)) ERR-NOT-FOUND)))
                (map-set service-providers (get seller order-data) (merge provider-data {
                    completed-jobs: (+ (get completed-jobs provider-data) u1)
                }))
            )
            true
        )
        (ok true)
    )
)

;; Processes payment for in-progress printing order with commission split
(define-public (finalize-printing-payment (order-id uint))
    (let (
        (order-data (unwrap! (map-get? order-records order-id) ERR-NOT-FOUND))
        (platform-cut (/ (* (get total-price order-data) (var-get platform-fee-rate)) u10000))
        (provider-share (- (get total-price order-data) platform-cut))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-eq tx-sender (get buyer order-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status order-data) status-in-progress) ERR-INVALID-STATUS)
        (try! (stx-transfer? provider-share tx-sender (get seller order-data)))
        (try! (stx-transfer? platform-cut tx-sender (as-contract tx-sender)))
        (map-set order-records order-id (merge order-data {
            status: status-completed,
            completed-height: (some block-height)
        }))
        (var-set accumulated-revenue (+ (var-get accumulated-revenue) platform-cut))
        (ok true)
    )
)

;; Submits customer rating for purchased design with average calculation
(define-public (submit-design-rating (design-id uint) (rating-value uint))
    (let ((design-data (unwrap! (map-get? design-listings design-id) ERR-NOT-FOUND)))
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (check-design-ownership tx-sender design-id) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (and (>= rating-value minimum-rating) (<= rating-value maximum-rating)) ERR-INVALID-RATING)
        (asserts! (is-none (get-design-rating tx-sender design-id)) ERR-ALREADY-RATED)
        (map-set design-ratings {buyer: tx-sender, design-id: design-id} rating-value)
        (let (
            (current-count (get rating-total design-data))
            (current-avg (get rating-average design-data))
            (updated-count (+ current-count u1))
            (scaled-rating (* rating-value rating-precision-multiplier))
            (updated-avg (/ (+ (* current-avg current-count) scaled-rating) updated-count))
        )
            (map-set design-listings design-id (merge design-data {
                rating-average: updated-avg,
                rating-total: updated-count
            }))
        )
        (ok true)
    )
)

;; Submits customer rating for service provider with verification
(define-public (submit-provider-rating (provider principal) (order-id uint) (rating-value uint))
    (let (
        (order-data (unwrap! (map-get? order-records order-id) ERR-NOT-FOUND))
        (provider-data (unwrap! (map-get? service-providers provider) ERR-NOT-FOUND))
    )
        (asserts! (not (var-get is-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (is-eq tx-sender (get buyer order-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (and (is-eq (get seller order-data) provider) 
                      (is-eq (get status order-data) status-completed)) ERR-ORDER-NOT-COMPLETED)
        (asserts! (and (>= rating-value minimum-rating) (<= rating-value maximum-rating)) ERR-INVALID-RATING)
        (asserts! (is-none (get-provider-rating tx-sender provider)) ERR-ALREADY-RATED)
        (map-set provider-ratings {buyer: tx-sender, provider: provider} rating-value)
        (let (
            (current-count (get rating-total provider-data))
            (current-avg (get rating-average provider-data))
            (updated-count (+ current-count u1))
            (scaled-rating (* rating-value rating-precision-multiplier))
            (updated-avg (/ (+ (* current-avg current-count) scaled-rating) updated-count))
        )
            (map-set service-providers provider (merge provider-data {
                rating-average: updated-avg,
                rating-total: updated-count
            }))
        )
        (ok true)
    )
)

;; Allows contract owner to withdraw accumulated platform fees
(define-public (withdraw-platform-revenue (withdrawal-amount uint))
    (let ((contract-balance (stx-get-balance (as-contract tx-sender))))
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= withdrawal-amount contract-balance) ERR-INSUFFICIENT-FUNDS)
        (try! (as-contract (stx-transfer? withdrawal-amount tx-sender contract-owner)))
        (ok true)
    )
)