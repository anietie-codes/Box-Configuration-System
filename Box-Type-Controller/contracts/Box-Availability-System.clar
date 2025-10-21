;; Fantasy Loot Box Configuration and Lifecycle Manager
;; Comprehensive system for managing loot box configurations, pricing models, 
;; supply constraints, temporal availability, purchase statistics, and 
;; administrative governance controls for the fantasy loot ecosystem

(define-constant contract-owner tx-sender)

(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PARAMETERS (err u102))
(define-constant ERR-OPERATIONS-SUSPENDED (err u103))
(define-constant ERR-TEMPORARILY-UNAVAILABLE (err u104))
(define-constant ERR-SUPPLY-LIMIT-EXCEEDED (err u105))
(define-constant ERR-PRICE-OUT-OF-BOUNDS (err u106))
(define-constant ERR-SUPPLY-OUT-OF-BOUNDS (err u107))
(define-constant ERR-INVALID-AVAILABILITY-WINDOW (err u108))
(define-constant ERR-INVALID-PRINCIPAL (err u109))
(define-constant ERR-INVALID-STRING-LENGTH (err u110))

(define-constant box-type-common u1)
(define-constant box-type-warrior u2)
(define-constant box-type-mage u3)
(define-constant box-type-archer u4)
(define-constant box-type-legendary u5)

(define-constant maximum-supply-limit u1000000)
(define-constant maximum-price-microstx u100000000)
(define-constant minimum-price-microstx u1000000)

(define-map loot-box-configurations
  { box-type-identifier: uint }
  {
    display-name: (string-ascii 50),
    detailed-description: (string-ascii 200),
    price-in-microstx: uint,
    maximum-available-supply: uint,
    currently-minted-supply: uint,
    availability-start-timestamp: uint,
    availability-end-timestamp: uint,
    is-currently-active: bool,
    is-temporarily-paused: bool,
    creation-timestamp: uint,
    last-modification-timestamp: uint,
    rarity-distribution-weights: (list 5 uint),
    reward-bonus-multiplier: uint
  }
)

(define-data-var sequential-box-type-counter uint u6)

(define-map authorized-administrators principal bool)

(define-data-var system-wide-pause-status bool false)

(define-map box-purchase-analytics
  { box-type-identifier: uint }
  {
    cumulative-purchases: uint,
    cumulative-openings: uint,
    total-revenue-collected: uint,
    most-recent-purchase-timestamp: uint
  }
)

(define-private (validate-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (validate-administrator-privileges)
  (or (validate-contract-owner) (default-to false (map-get? authorized-administrators tx-sender)))
)

(define-private (validate-principal-input (principal-to-check principal))
  (and 
    (not (is-eq principal-to-check contract-owner))
    (not (is-eq principal-to-check (as-contract tx-sender)))
  )
)

(define-private (validate-box-type-exists (box-type-identifier uint))
  (is-some (map-get? loot-box-configurations { box-type-identifier: box-type-identifier }))
)

(define-private (validate-string-length (input-string (string-ascii 50)))
  (> (len input-string) u0)
)

(define-private (validate-description-length (input-description (string-ascii 200)))
  (> (len input-description) u0)
)

(define-public (grant-administrator-privileges (administrator-principal principal))
  (begin
    (asserts! (validate-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-input administrator-principal) ERR-INVALID-PRINCIPAL)
    (ok (map-set authorized-administrators administrator-principal true))
  )
)

(define-public (revoke-administrator-privileges (administrator-principal principal))
  (begin
    (asserts! (validate-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-input administrator-principal) ERR-INVALID-PRINCIPAL)
    (ok (map-delete authorized-administrators administrator-principal))
  )
)

(define-public (register-new-loot-box-configuration 
  (display-name (string-ascii 50))
  (detailed-description (string-ascii 200))
  (price-in-microstx uint)
  (maximum-available-supply uint)
  (availability-start-timestamp uint)
  (availability-end-timestamp uint)
  (rarity-distribution-weights (list 5 uint))
  (reward-bonus-multiplier uint)
)
  (let
    (
      (new-box-type-identifier (var-get sequential-box-type-counter))
      (current-block-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (validate-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-string-length display-name) ERR-INVALID-STRING-LENGTH)
    (asserts! (validate-description-length detailed-description) ERR-INVALID-STRING-LENGTH)
    (asserts! (and (>= price-in-microstx minimum-price-microstx) (<= price-in-microstx maximum-price-microstx)) ERR-PRICE-OUT-OF-BOUNDS)
    (asserts! (and (> maximum-available-supply u0) (<= maximum-available-supply maximum-supply-limit)) ERR-SUPPLY-OUT-OF-BOUNDS)
    (asserts! (< availability-start-timestamp availability-end-timestamp) ERR-INVALID-AVAILABILITY-WINDOW)
    (asserts! (is-eq (len rarity-distribution-weights) u5) ERR-INVALID-PARAMETERS)
    (asserts! (> reward-bonus-multiplier u0) ERR-INVALID-PARAMETERS)
    
    (map-set loot-box-configurations
      { box-type-identifier: new-box-type-identifier }
      {
        display-name: display-name,
        detailed-description: detailed-description,
        price-in-microstx: price-in-microstx,
        maximum-available-supply: maximum-available-supply,
        currently-minted-supply: u0,
        availability-start-timestamp: availability-start-timestamp,
        availability-end-timestamp: availability-end-timestamp,
        is-currently-active: true,
        is-temporarily-paused: false,
        creation-timestamp: current-block-timestamp,
        last-modification-timestamp: current-block-timestamp,
        rarity-distribution-weights: rarity-distribution-weights,
        reward-bonus-multiplier: reward-bonus-multiplier
      }
    )
    
    (map-set box-purchase-analytics
      { box-type-identifier: new-box-type-identifier }
      {
        cumulative-purchases: u0,
        cumulative-openings: u0,
        total-revenue-collected: u0,
        most-recent-purchase-timestamp: u0
      }
    )
    
    (var-set sequential-box-type-counter (+ new-box-type-identifier u1))
    (ok new-box-type-identifier)
  )
)

(define-public (modify-box-pricing (box-type-identifier uint) (updated-price-microstx uint))
  (let
    (
      (existing-configuration (unwrap! (map-get? loot-box-configurations { box-type-identifier: box-type-identifier }) ERR-RESOURCE-NOT-FOUND))
      (current-block-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (validate-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-box-type-exists box-type-identifier) ERR-RESOURCE-NOT-FOUND)
    (asserts! (and (>= updated-price-microstx minimum-price-microstx) (<= updated-price-microstx maximum-price-microstx)) ERR-PRICE-OUT-OF-BOUNDS)
    
    (ok (map-set loot-box-configurations
      { box-type-identifier: box-type-identifier }
      (merge existing-configuration { 
        price-in-microstx: updated-price-microstx,
        last-modification-timestamp: current-block-timestamp
      })
    ))
  )
)

(define-public (configure-box-availability-parameters 
  (box-type-identifier uint) 
  (updated-maximum-supply uint) 
  (updated-start-timestamp uint) 
  (updated-end-timestamp uint)
  (updated-active-status bool)
)
  (let
    (
      (existing-configuration (unwrap! (map-get? loot-box-configurations { box-type-identifier: box-type-identifier }) ERR-RESOURCE-NOT-FOUND))
      (current-block-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (validate-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-box-type-exists box-type-identifier) ERR-RESOURCE-NOT-FOUND)
    (asserts! (and (> updated-maximum-supply u0) (<= updated-maximum-supply maximum-supply-limit)) ERR-SUPPLY-OUT-OF-BOUNDS)
    (asserts! (< updated-start-timestamp updated-end-timestamp) ERR-INVALID-AVAILABILITY-WINDOW)
    (asserts! (>= updated-maximum-supply (get currently-minted-supply existing-configuration)) ERR-SUPPLY-OUT-OF-BOUNDS)
    
    (ok (map-set loot-box-configurations
      { box-type-identifier: box-type-identifier }
      (merge existing-configuration { 
        maximum-available-supply: updated-maximum-supply,
        availability-start-timestamp: updated-start-timestamp,
        availability-end-timestamp: updated-end-timestamp,
        is-currently-active: updated-active-status,
        last-modification-timestamp: current-block-timestamp
      })
    ))
  )
)

(define-public (toggle-box-pause-state (box-type-identifier uint) (should-pause bool))
  (let
    (
      (existing-configuration (unwrap! (map-get? loot-box-configurations { box-type-identifier: box-type-identifier }) ERR-RESOURCE-NOT-FOUND))
      (current-block-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (asserts! (validate-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-box-type-exists box-type-identifier) ERR-RESOURCE-NOT-FOUND)
    
    (ok (map-set loot-box-configurations
      { box-type-identifier: box-type-identifier }
      (merge existing-configuration { 
        is-temporarily-paused: should-pause,
        last-modification-timestamp: current-block-timestamp
      })
    ))
  )
)

(define-public (toggle-system-wide-pause (should-pause bool))
  (begin
    (asserts! (validate-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (ok (var-set system-wide-pause-status should-pause))
  )
)

(define-read-only (retrieve-comprehensive-box-details (box-type-identifier uint))
  (let
    (
      (configuration-data (map-get? loot-box-configurations { box-type-identifier: box-type-identifier }))
      (analytics-data (map-get? box-purchase-analytics { box-type-identifier: box-type-identifier }))
    )
    (match configuration-data
      box-configuration (ok {
        box-info: box-configuration,
        stats: (default-to {
          cumulative-purchases: u0,
          cumulative-openings: u0,
          total-revenue-collected: u0,
          most-recent-purchase-timestamp: u0
        } analytics-data)
      })
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

(define-read-only (retrieve-all-active-configurations)
  (ok (list 
    (retrieve-comprehensive-box-details box-type-common)
    (retrieve-comprehensive-box-details box-type-warrior)
    (retrieve-comprehensive-box-details box-type-mage)
    (retrieve-comprehensive-box-details box-type-archer)
    (retrieve-comprehensive-box-details box-type-legendary)
  ))
)

(define-read-only (check-box-purchase-eligibility (box-type-identifier uint))
  (let
    (
      (configuration-data (unwrap! (map-get? loot-box-configurations { box-type-identifier: box-type-identifier }) ERR-RESOURCE-NOT-FOUND))
      (current-block-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (system-paused (var-get system-wide-pause-status))
    )
    (ok (and
      (get is-currently-active configuration-data)
      (not (get is-temporarily-paused configuration-data))
      (not system-paused)
      (>= current-block-timestamp (get availability-start-timestamp configuration-data))
      (<= current-block-timestamp (get availability-end-timestamp configuration-data))
      (< (get currently-minted-supply configuration-data) (get maximum-available-supply configuration-data))
    ))
  )
)

(define-read-only (retrieve-box-price (box-type-identifier uint))
  (match (map-get? loot-box-configurations { box-type-identifier: box-type-identifier })
    configuration-data (ok (get price-in-microstx configuration-data))
    ERR-RESOURCE-NOT-FOUND
  )
)

(define-read-only (calculate-remaining-supply (box-type-identifier uint))
  (match (map-get? loot-box-configurations { box-type-identifier: box-type-identifier })
    configuration-data (ok (- (get maximum-available-supply configuration-data) (get currently-minted-supply configuration-data)))
    ERR-RESOURCE-NOT-FOUND
  )
)

(define-public (record-box-purchase (box-type-identifier uint) (quantity-purchased uint))
  (let
    (
      (configuration-data (unwrap! (map-get? loot-box-configurations { box-type-identifier: box-type-identifier }) ERR-RESOURCE-NOT-FOUND))
      (analytics-data (default-to {
        cumulative-purchases: u0,
        cumulative-openings: u0,
        total-revenue-collected: u0,
        most-recent-purchase-timestamp: u0
      } (map-get? box-purchase-analytics { box-type-identifier: box-type-identifier })))
      (current-block-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (updated-supply-count (+ (get currently-minted-supply configuration-data) quantity-purchased))
      (calculated-revenue (+ (get total-revenue-collected analytics-data) (* quantity-purchased (get price-in-microstx configuration-data))))
    )
    (asserts! (validate-box-type-exists box-type-identifier) ERR-RESOURCE-NOT-FOUND)
    (asserts! (> quantity-purchased u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= updated-supply-count (get maximum-available-supply configuration-data)) ERR-SUPPLY-LIMIT-EXCEEDED)
    
    (map-set loot-box-configurations
      { box-type-identifier: box-type-identifier }
      (merge configuration-data { currently-minted-supply: updated-supply-count })
    )
    
    (map-set box-purchase-analytics
      { box-type-identifier: box-type-identifier }
      (merge analytics-data {
        cumulative-purchases: (+ (get cumulative-purchases analytics-data) quantity-purchased),
        total-revenue-collected: calculated-revenue,
        most-recent-purchase-timestamp: current-block-timestamp
      })
    )
    
    (ok true)
  )
)

(define-public (record-box-opening (box-type-identifier uint) (quantity-opened uint))
  (let
    (
      (analytics-data (default-to {
        cumulative-purchases: u0,
        cumulative-openings: u0,
        total-revenue-collected: u0,
        most-recent-purchase-timestamp: u0
      } (map-get? box-purchase-analytics { box-type-identifier: box-type-identifier })))
    )
    (asserts! (validate-box-type-exists box-type-identifier) ERR-RESOURCE-NOT-FOUND)
    (asserts! (> quantity-opened u0) ERR-INVALID-PARAMETERS)
    
    (ok (map-set box-purchase-analytics
      { box-type-identifier: box-type-identifier }
      (merge analytics-data {
        cumulative-openings: (+ (get cumulative-openings analytics-data) quantity-opened)
      })
    ))
  )
)

(define-private (initialize-default-box-configurations)
  (begin
    (map-set loot-box-configurations
      { box-type-identifier: box-type-common }
      {
        display-name: "Common Loot Box",
        detailed-description: "Basic loot box with common items and small chance for rare drops",
        price-in-microstx: u5000000,
        maximum-available-supply: u100000,
        currently-minted-supply: u0,
        availability-start-timestamp: u0,
        availability-end-timestamp: u999999999999,
        is-currently-active: true,
        is-temporarily-paused: false,
        creation-timestamp: u0,
        last-modification-timestamp: u0,
        rarity-distribution-weights: (list u6000 u2500 u1000 u400 u100),
        reward-bonus-multiplier: u100
      }
    )
    
    (map-set loot-box-configurations
      { box-type-identifier: box-type-warrior }
      {
        display-name: "Warrior Loot Box",
        detailed-description: "Warrior-themed box with weapons and armor",
        price-in-microstx: u10000000,
        maximum-available-supply: u50000,
        currently-minted-supply: u0,
        availability-start-timestamp: u0,
        availability-end-timestamp: u999999999999,
        is-currently-active: true,
        is-temporarily-paused: false,
        creation-timestamp: u0,
        last-modification-timestamp: u0,
        rarity-distribution-weights: (list u5000 u3000 u1500 u500 u100),
        reward-bonus-multiplier: u110
      }
    )
    
    (map-set loot-box-configurations
      { box-type-identifier: box-type-mage }
      {
        display-name: "Mage Loot Box",
        detailed-description: "Magical items and spell components",
        price-in-microstx: u10000000,
        maximum-available-supply: u50000,
        currently-minted-supply: u0,
        availability-start-timestamp: u0,
        availability-end-timestamp: u999999999999,
        is-currently-active: true,
        is-temporarily-paused: false,
        creation-timestamp: u0,
        last-modification-timestamp: u0,
        rarity-distribution-weights: (list u5000 u3000 u1500 u500 u100),
        reward-bonus-multiplier: u110
      }
    )
    
    (map-set loot-box-configurations
      { box-type-identifier: box-type-archer }
      {
        display-name: "Archer Loot Box",
        detailed-description: "Ranged weapons and agility gear",
        price-in-microstx: u10000000,
        maximum-available-supply: u50000,
        currently-minted-supply: u0,
        availability-start-timestamp: u0,
        availability-end-timestamp: u999999999999,
        is-currently-active: true,
        is-temporarily-paused: false,
        creation-timestamp: u0,
        last-modification-timestamp: u0,
        rarity-distribution-weights: (list u5000 u3000 u1500 u500 u100),
        reward-bonus-multiplier: u110
      }
    )
    
    (map-set loot-box-configurations
      { box-type-identifier: box-type-legendary }
      {
        display-name: "Legendary Loot Box",
        detailed-description: "Premium box with guaranteed rare items",
        price-in-microstx: u50000000,
        maximum-available-supply: u10000,
        currently-minted-supply: u0,
        availability-start-timestamp: u0,
        availability-end-timestamp: u999999999999,
        is-currently-active: true,
        is-temporarily-paused: false,
        creation-timestamp: u0,
        last-modification-timestamp: u0,
        rarity-distribution-weights: (list u2000 u3000 u3000 u1500 u500),
        reward-bonus-multiplier: u150
      }
    )
    
    (map-set box-purchase-analytics { box-type-identifier: box-type-common } {
      cumulative-purchases: u0, cumulative-openings: u0, total-revenue-collected: u0, most-recent-purchase-timestamp: u0
    })
    (map-set box-purchase-analytics { box-type-identifier: box-type-warrior } {
      cumulative-purchases: u0, cumulative-openings: u0, total-revenue-collected: u0, most-recent-purchase-timestamp: u0
    })
    (map-set box-purchase-analytics { box-type-identifier: box-type-mage } {
      cumulative-purchases: u0, cumulative-openings: u0, total-revenue-collected: u0, most-recent-purchase-timestamp: u0
    })
    (map-set box-purchase-analytics { box-type-identifier: box-type-archer } {
      cumulative-purchases: u0, cumulative-openings: u0, total-revenue-collected: u0, most-recent-purchase-timestamp: u0
    })
    (map-set box-purchase-analytics { box-type-identifier: box-type-legendary } {
      cumulative-purchases: u0, cumulative-openings: u0, total-revenue-collected: u0, most-recent-purchase-timestamp: u0
    })
  )
)

(initialize-default-box-configurations)