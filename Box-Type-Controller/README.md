# Fantasy Loot Box Configuration and Lifecycle Manager

## Overview

A comprehensive smart contract for managing fantasy loot box configurations, pricing models, supply constraints, temporal availability, purchase statistics, and administrative governance controls built on the Stacks blockchain using Clarity.

## Features

### Core Functionality
- Multiple loot box types with unique configurations
- Dynamic pricing management (1-100 STX range)
- Supply limit enforcement (up to 1,000,000 units per box type)
- Temporal availability windows
- Real-time purchase eligibility validation
- Comprehensive analytics tracking

### Administrative Controls
- Multi-administrator support with privilege management
- System-wide emergency pause functionality
- Per-box pause controls
- Flexible configuration updates

### Analytics and Tracking
- Cumulative purchase tracking
- Opening statistics
- Revenue collection monitoring
- Recent activity timestamps

## Contract Structure

### Constants

#### Error Codes
- `ERR-UNAUTHORIZED-ACCESS (u100)` - Caller lacks required permissions
- `ERR-RESOURCE-NOT-FOUND (u101)` - Box type does not exist
- `ERR-INVALID-PARAMETERS (u102)` - Invalid input parameters
- `ERR-OPERATIONS-SUSPENDED (u103)` - Operations are paused
- `ERR-TEMPORARILY-UNAVAILABLE (u104)` - Box temporarily unavailable
- `ERR-SUPPLY-LIMIT-EXCEEDED (u105)` - Purchase exceeds available supply
- `ERR-PRICE-OUT-OF-BOUNDS (u106)` - Price outside valid range
- `ERR-SUPPLY-OUT-OF-BOUNDS (u107)` - Supply outside valid range
- `ERR-INVALID-AVAILABILITY-WINDOW (u108)` - Invalid time window
- `ERR-INVALID-PRINCIPAL (u109)` - Invalid principal address
- `ERR-INVALID-STRING-LENGTH (u110)` - String length validation failed

#### Box Types
- `box-type-common (u1)` - Basic loot box
- `box-type-warrior (u2)` - Warrior-themed box
- `box-type-mage (u3)` - Magic-themed box
- `box-type-archer (u4)` - Ranged combat box
- `box-type-legendary (u5)` - Premium box

#### Limits
- `maximum-supply-limit` - 1,000,000 units
- `maximum-price-microstx` - 100,000,000 microstacks (100 STX)
- `minimum-price-microstx` - 1,000,000 microstacks (1 STX)

### Data Structures

#### Loot Box Configuration
```clarity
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
```

#### Purchase Analytics
```clarity
{
  cumulative-purchases: uint,
  cumulative-openings: uint,
  total-revenue-collected: uint,
  most-recent-purchase-timestamp: uint
}
```

## Public Functions

### Administrative Functions

#### grant-administrator-privileges
Grants administrative privileges to a principal.
```clarity
(grant-administrator-privileges (administrator-principal principal))
```
- Requires: Contract owner
- Parameters: Target principal address
- Returns: `(ok bool)` on success

#### revoke-administrator-privileges
Revokes administrative privileges from a principal.
```clarity
(revoke-administrator-privileges (administrator-principal principal))
```
- Requires: Contract owner
- Parameters: Target principal address
- Returns: `(ok bool)` on success

#### register-new-loot-box-configuration
Creates a new loot box type with custom configuration.
```clarity
(register-new-loot-box-configuration 
  (display-name (string-ascii 50))
  (detailed-description (string-ascii 200))
  (price-in-microstx uint)
  (maximum-available-supply uint)
  (availability-start-timestamp uint)
  (availability-end-timestamp uint)
  (rarity-distribution-weights (list 5 uint))
  (reward-bonus-multiplier uint))
```
- Requires: Administrator privileges
- Returns: `(ok uint)` with new box type identifier

#### modify-box-pricing
Updates the price of an existing loot box type.
```clarity
(modify-box-pricing (box-type-identifier uint) (updated-price-microstx uint))
```
- Requires: Administrator privileges
- Parameters: Box type ID and new price in microstacks
- Returns: `(ok bool)` on success

#### configure-box-availability-parameters
Updates supply and availability settings for a box type.
```clarity
(configure-box-availability-parameters 
  (box-type-identifier uint) 
  (updated-maximum-supply uint) 
  (updated-start-timestamp uint) 
  (updated-end-timestamp uint)
  (updated-active-status bool))
```
- Requires: Administrator privileges
- Returns: `(ok bool)` on success

#### toggle-box-pause-state
Pauses or unpauses a specific box type.
```clarity
(toggle-box-pause-state (box-type-identifier uint) (should-pause bool))
```
- Requires: Administrator privileges
- Returns: `(ok bool)` on success

#### toggle-system-wide-pause
Enables or disables system-wide pause affecting all boxes.
```clarity
(toggle-system-wide-pause (should-pause bool))
```
- Requires: Administrator privileges
- Returns: `(ok bool)` on success

### Purchase Recording Functions

#### record-box-purchase
Records a loot box purchase and updates supply/analytics.
```clarity
(record-box-purchase (box-type-identifier uint) (quantity-purchased uint))
```
- Parameters: Box type ID and quantity
- Returns: `(ok bool)` on success
- Updates: Supply count, purchase count, revenue, timestamp

#### record-box-opening
Records when loot boxes are opened.
```clarity
(record-box-opening (box-type-identifier uint) (quantity-opened uint))
```
- Parameters: Box type ID and quantity opened
- Returns: `(ok bool)` on success
- Updates: Opening count in analytics

## Read-Only Functions

### retrieve-comprehensive-box-details
Returns complete configuration and analytics for a box type.
```clarity
(retrieve-comprehensive-box-details (box-type-identifier uint))
```
- Returns: Configuration data and analytics

### retrieve-all-active-configurations
Returns details for all default box types.
```clarity
(retrieve-all-active-configurations)
```
- Returns: List of all box configurations

### check-box-purchase-eligibility
Validates if a box type can currently be purchased.
```clarity
(check-box-purchase-eligibility (box-type-identifier uint))
```
- Returns: `(ok bool)` indicating eligibility
- Checks: Active status, pause state, time window, supply availability

### retrieve-box-price
Gets the current price for a box type.
```clarity
(retrieve-box-price (box-type-identifier uint))
```
- Returns: `(ok uint)` price in microstacks

### calculate-remaining-supply
Calculates available supply for a box type.
```clarity
(calculate-remaining-supply (box-type-identifier uint))
```
- Returns: `(ok uint)` remaining quantity

## Default Box Configurations

The contract initializes with five pre-configured box types:

### Common Loot Box (Type 1)
- Price: 5 STX
- Supply: 100,000
- Rarity weights: [6000, 2500, 1000, 400, 100]
- Bonus multiplier: 100

### Warrior Loot Box (Type 2)
- Price: 10 STX
- Supply: 50,000
- Rarity weights: [5000, 3000, 1500, 500, 100]
- Bonus multiplier: 110

### Mage Loot Box (Type 3)
- Price: 10 STX
- Supply: 50,000
- Rarity weights: [5000, 3000, 1500, 500, 100]
- Bonus multiplier: 110

### Archer Loot Box (Type 4)
- Price: 10 STX
- Supply: 50,000
- Rarity weights: [5000, 3000, 1500, 500, 100]
- Bonus multiplier: 110

### Legendary Loot Box (Type 5)
- Price: 50 STX
- Supply: 10,000
- Rarity weights: [2000, 3000, 3000, 1500, 500]
- Bonus multiplier: 150