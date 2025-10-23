;; Collaborative Subscription NFT Platform
;; A decentralized platform that enables users to pool resources and share subscription costs
;; through NFT-based membership tokens. Each NFT represents access rights to a specific
;; subscription service within a cost-sharing pool.

(define-non-fungible-token membership-pass uint)

(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-TOKEN-OWNER (err u101))
(define-constant ERR-MEMBERSHIP-NOT-FOUND (err u102))
(define-constant ERR-PAYMENT-INSUFFICIENT (err u103))
(define-constant ERR-POOL-CAPACITY-REACHED (err u104))
(define-constant ERR-ACCESS-PERIOD-EXPIRED (err u105))
(define-constant ERR-SERVICE-NOT-AVAILABLE (err u106))
(define-constant ERR-INVALID-SERVICE-NAME (err u107))
(define-constant ERR-INVALID-COST-AMOUNT (err u108))
(define-constant ERR-INVALID-DURATION (err u109))
(define-constant ERR-INVALID-RECIPIENT (err u110))
(define-constant ERR-INVALID-POOL-CAPACITY (err u111))

(define-constant deployer-address tx-sender)
(define-constant minimum-subscription-cost u100000)
(define-constant maximum-subscription-cost u1000000000)
(define-constant minimum-duration-blocks u144)
(define-constant absolute-maximum-capacity u100)

(define-data-var next-available-token-id uint u0)
(define-data-var base-membership-cost uint u1000000)
(define-data-var maximum-members-per-pool uint u10)
(define-data-var next-available-pool-id uint u0)

(define-map membership-token-details
  uint
  {
    subscription-service: (string-ascii 50),
    access-expiration-block: uint,
    permission-level: (string-ascii 100),
    associated-pool-id: uint,
    initial-holder: principal
  }
)

(define-map subscription-pool-registry
  uint
  {
    service-provider-name: (string-ascii 50),
    total-monthly-fee: uint,
    active-member-count: uint,
    access-duration-blocks: uint,
    pool-administrator: principal,
    operational-status: bool
  }
)

(define-map member-subscription-access
  {holder: principal, service: (string-ascii 50)}
  {
    membership-token-id: uint,
    most-recent-access-block: uint,
    total-access-attempts: uint
  }
)

(define-map pool-membership-records
  {subscription-pool-id: uint, participant: principal}
  {
    assigned-token-id: uint,
    enrollment-block-height: uint,
    financial-contribution: uint
  }
)

(define-read-only (retrieve-membership-details (token-identifier uint))
  (map-get? membership-token-details token-identifier)
)

(define-read-only (retrieve-pool-configuration (pool-identifier uint))
  (map-get? subscription-pool-registry pool-identifier)
)

(define-read-only (validate-service-access (account principal) (service-name (string-ascii 50)))
  (match (map-get? member-subscription-access {holder: account, service: service-name})
    subscription-record
    (let ((token-identifier (get membership-token-id subscription-record)))
      (match (map-get? membership-token-details token-identifier)
        token-data
        (and
          (is-eq (nft-get-owner? membership-pass token-identifier) (some account))
          (> (get access-expiration-block token-data) stacks-block-height)
        )
        false
      )
    )
    false
  )
)

(define-read-only (lookup-user-membership (account principal) (service-name (string-ascii 50)))
  (map-get? member-subscription-access {holder: account, service: service-name})
)

(define-read-only (fetch-token-owner (token-identifier uint))
  (ok (nft-get-owner? membership-pass token-identifier))
)

(define-read-only (get-current-token-counter)
  (ok (var-get next-available-token-id))
)

(define-read-only (generate-metadata-uri (token-identifier uint))
  (ok (some (concat "https://api.subscriptionpool.com/metadata/" (convert-number-to-string token-identifier))))
)

(define-read-only (convert-number-to-string (numeric-value uint))
  (if (is-eq numeric-value u0) "0"
  (if (is-eq numeric-value u1) "1"
  (if (is-eq numeric-value u2) "2"
  (if (is-eq numeric-value u3) "3"
  (if (is-eq numeric-value u4) "4"
  (if (is-eq numeric-value u5) "5"
  (if (is-eq numeric-value u6) "6"
  (if (is-eq numeric-value u7) "7"
  (if (is-eq numeric-value u8) "8"
  (if (is-eq numeric-value u9) "9"
  "unknown"))))))))))
)

(define-private (validate-service-name (service-name (string-ascii 50)))
  (> (len service-name) u0)
)

(define-private (validate-cost-range (cost-amount uint))
  (and
    (>= cost-amount minimum-subscription-cost)
    (<= cost-amount maximum-subscription-cost)
  )
)

(define-private (validate-duration (block-duration uint))
  (>= block-duration minimum-duration-blocks)
)

(define-private (validate-capacity (capacity uint))
  (and
    (> capacity u0)
    (<= capacity absolute-maximum-capacity)
  )
)

(define-public (establish-subscription-pool
  (service-identifier (string-ascii 50))
  (monthly-subscription-cost uint)
  (duration-in-blocks uint)
)
  (let
    (
      (new-pool-identifier (+ (var-get next-available-pool-id) u1))
    )
    (asserts! (validate-service-name service-identifier) ERR-INVALID-SERVICE-NAME)
    (asserts! (validate-cost-range monthly-subscription-cost) ERR-INVALID-COST-AMOUNT)
    (asserts! (validate-duration duration-in-blocks) ERR-INVALID-DURATION)
    (map-set subscription-pool-registry new-pool-identifier {
      service-provider-name: service-identifier,
      total-monthly-fee: monthly-subscription-cost,
      active-member-count: u0,
      access-duration-blocks: duration-in-blocks,
      pool-administrator: tx-sender,
      operational-status: true
    })
    (var-set next-available-pool-id new-pool-identifier)
    (ok new-pool-identifier)
  )
)

(define-public (enroll-in-subscription-pool (pool-identifier uint))
  (let
    (
      (pool-configuration (unwrap! (map-get? subscription-pool-registry pool-identifier) ERR-MEMBERSHIP-NOT-FOUND))
      (current-participant-count (get active-member-count pool-configuration))
      (maximum-pool-capacity (var-get maximum-members-per-pool))
      (individual-share-amount (/ (get total-monthly-fee pool-configuration) maximum-pool-capacity))
      (new-membership-token-id (+ (var-get next-available-token-id) u1))
      (calculated-expiration-block (+ stacks-block-height (get access-duration-blocks pool-configuration)))
    )
    (asserts! (< current-participant-count maximum-pool-capacity) ERR-POOL-CAPACITY-REACHED)
    (asserts! (get operational-status pool-configuration) ERR-MEMBERSHIP-NOT-FOUND)
    (try! (stx-transfer? individual-share-amount tx-sender (get pool-administrator pool-configuration)))
    (try! (nft-mint? membership-pass new-membership-token-id tx-sender))
    (map-set membership-token-details new-membership-token-id {
      subscription-service: (get service-provider-name pool-configuration),
      access-expiration-block: calculated-expiration-block,
      permission-level: "full-access",
      associated-pool-id: pool-identifier,
      initial-holder: tx-sender
    })
    (map-set member-subscription-access
      {holder: tx-sender, service: (get service-provider-name pool-configuration)}
      {
        membership-token-id: new-membership-token-id,
        most-recent-access-block: stacks-block-height,
        total-access-attempts: u0
      }
    )
    (map-set pool-membership-records
      {subscription-pool-id: pool-identifier, participant: tx-sender}
      {
        assigned-token-id: new-membership-token-id,
        enrollment-block-height: stacks-block-height,
        financial-contribution: individual-share-amount
      }
    )
    (map-set subscription-pool-registry pool-identifier
      (merge pool-configuration {active-member-count: (+ current-participant-count u1)})
    )
    (var-set next-available-token-id new-membership-token-id)
    (ok new-membership-token-id)
  )
)

(define-public (transfer-membership-token (token-identifier uint) (current-holder principal) (new-holder principal))
  (begin
    (asserts! (is-eq tx-sender current-holder) ERR-INVALID-TOKEN-OWNER)
    (asserts! (is-eq (some current-holder) (nft-get-owner? membership-pass token-identifier)) ERR-INVALID-TOKEN-OWNER)
    (asserts! (not (is-eq current-holder new-holder)) ERR-INVALID-RECIPIENT)
    (asserts! (not (is-eq new-holder deployer-address)) ERR-INVALID-RECIPIENT)
    (try! (nft-transfer? membership-pass token-identifier current-holder new-holder))
    (match (map-get? membership-token-details token-identifier)
      token-info
      (map-set member-subscription-access
        {holder: new-holder, service: (get subscription-service token-info)}
        {
          membership-token-id: token-identifier,
          most-recent-access-block: stacks-block-height,
          total-access-attempts: u0
        }
      )
      false
    )
    (match (map-get? membership-token-details token-identifier)
      token-info
      (map-delete member-subscription-access {holder: current-holder, service: (get subscription-service token-info)})
      false
    )
    (ok true)
  )
)

(define-public (authenticate-and-record-usage (service-identifier (string-ascii 50)))
  (let
    (
      (access-record (unwrap! (map-get? member-subscription-access {holder: tx-sender, service: service-identifier}) ERR-MEMBERSHIP-NOT-FOUND))
      (token-identifier (get membership-token-id access-record))
      (token-information (unwrap! (map-get? membership-token-details token-identifier) ERR-MEMBERSHIP-NOT-FOUND))
    )
    (asserts! (validate-service-name service-identifier) ERR-INVALID-SERVICE-NAME)
    (asserts! (> (get access-expiration-block token-information) stacks-block-height) ERR-ACCESS-PERIOD-EXPIRED)
    (asserts! (is-eq (nft-get-owner? membership-pass token-identifier) (some tx-sender)) ERR-INVALID-TOKEN-OWNER)
    (map-set member-subscription-access
      {holder: tx-sender, service: service-identifier}
      {
        membership-token-id: token-identifier,
        most-recent-access-block: stacks-block-height,
        total-access-attempts: (+ (get total-access-attempts access-record) u1)
      }
    )
    (ok true)
  )
)

(define-public (prolong-pool-access-period (pool-identifier uint) (extra-blocks uint))
  (let
    (
      (pool-configuration (unwrap! (map-get? subscription-pool-registry pool-identifier) ERR-MEMBERSHIP-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get pool-administrator pool-configuration)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-duration extra-blocks) ERR-INVALID-DURATION)
    (map-set subscription-pool-registry pool-identifier
      (merge pool-configuration {access-duration-blocks: (+ (get access-duration-blocks pool-configuration) extra-blocks)})
    )
    (ok true)
  )
)

(define-public (terminate-pool-operations (pool-identifier uint))
  (let
    (
      (pool-configuration (unwrap! (map-get? subscription-pool-registry pool-identifier) ERR-MEMBERSHIP-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get pool-administrator pool-configuration)) ERR-UNAUTHORIZED-ACCESS)
    (map-set subscription-pool-registry pool-identifier
      (merge pool-configuration {operational-status: false})
    )
    (ok true)
  )
)

(define-public (modify-global-pool-parameters (updated-base-cost uint) (updated-maximum-capacity uint))
  (begin
    (asserts! (is-eq tx-sender deployer-address) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-cost-range updated-base-cost) ERR-INVALID-COST-AMOUNT)
    (asserts! (validate-capacity updated-maximum-capacity) ERR-INVALID-POOL-CAPACITY)
    (var-set base-membership-cost updated-base-cost)
    (var-set maximum-members-per-pool updated-maximum-capacity)
    (ok true)
  )
)