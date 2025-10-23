# Collaborative Subscription NFT Platform

A decentralized platform built on the Stacks blockchain that enables users to pool resources and share subscription costs through NFT-based membership tokens. Each NFT represents access rights to a specific subscription service within a cost-sharing pool.

## Overview

This smart contract implements a subscription-sharing economy where multiple users can jointly subscribe to services at reduced individual costs. Members receive NFT tokens that serve as proof of membership and access credentials for their shared subscriptions.

## Key Features

- Create subscription pools for different services
- Mint NFT membership passes for pool participants
- Transfer membership tokens between users
- Validate and track service access
- Manage pool capacity and duration
- Pool administrator controls
- Automated cost distribution among members

## Contract Constants

### Error Codes
- `ERR-UNAUTHORIZED-ACCESS` (u100): Unauthorized operation attempt
- `ERR-INVALID-TOKEN-OWNER` (u101): Token ownership verification failed
- `ERR-MEMBERSHIP-NOT-FOUND` (u102): Membership or pool not found
- `ERR-PAYMENT-INSUFFICIENT` (u103): Insufficient payment provided
- `ERR-POOL-CAPACITY-REACHED` (u104): Pool has reached maximum capacity
- `ERR-ACCESS-PERIOD-EXPIRED` (u105): Membership access period has expired
- `ERR-SERVICE-NOT-AVAILABLE` (u106): Service is not available
- `ERR-INVALID-SERVICE-NAME` (u107): Invalid service name provided
- `ERR-INVALID-COST-AMOUNT` (u108): Cost amount outside valid range
- `ERR-INVALID-DURATION` (u109): Duration value is invalid
- `ERR-INVALID-RECIPIENT` (u110): Invalid recipient address
- `ERR-INVALID-POOL-CAPACITY` (u111): Invalid pool capacity value

### Configuration Parameters
- `minimum-subscription-cost`: 100,000 microSTX
- `maximum-subscription-cost`: 1,000,000,000 microSTX
- `minimum-duration-blocks`: 144 blocks
- `absolute-maximum-capacity`: 100 members per pool
- Default `base-membership-cost`: 1,000,000 microSTX
- Default `maximum-members-per-pool`: 10 members

## Data Structures

### Membership Token Details
Stores information about each NFT membership token:
- `subscription-service`: Name of the service (max 50 characters)
- `access-expiration-block`: Block height when access expires
- `permission-level`: Access level string (max 100 characters)
- `associated-pool-id`: ID of the subscription pool
- `initial-holder`: Original token holder's address

### Subscription Pool Registry
Manages subscription pool configurations:
- `service-provider-name`: Name of the service provider
- `total-monthly-fee`: Total subscription cost for the pool
- `active-member-count`: Current number of pool members
- `access-duration-blocks`: Duration of access in blocks
- `pool-administrator`: Address of the pool admin
- `operational-status`: Whether the pool is active

### Member Subscription Access
Tracks user access to services:
- `membership-token-id`: Associated NFT token ID
- `most-recent-access-block`: Last access block height
- `total-access-attempts`: Cumulative access count

### Pool Membership Records
Records individual participation in pools:
- `assigned-token-id`: NFT token assigned to member
- `enrollment-block-height`: Block when user joined
- `financial-contribution`: Amount paid by member

## Public Functions

### establish-subscription-pool
Creates a new subscription pool for a service.

Parameters:
- `service-identifier`: Name of the service (string-ascii 50)
- `monthly-subscription-cost`: Total monthly cost in microSTX (uint)
- `duration-in-blocks`: Access duration in blocks (uint)

Returns: Pool ID (uint)

### enroll-in-subscription-pool
Allows a user to join an existing subscription pool.

Parameters:
- `pool-identifier`: ID of the pool to join (uint)

Returns: Membership token ID (uint)

Process:
- Validates pool capacity and status
- Calculates individual share (total cost divided by max capacity)
- Transfers payment to pool administrator
- Mints NFT membership token
- Updates all relevant records

### transfer-membership-token
Transfers a membership NFT to another user.

Parameters:
- `token-identifier`: ID of the token to transfer (uint)
- `current-holder`: Current owner's address (principal)
- `new-holder`: Recipient's address (principal)

Returns: Success boolean

Restrictions:
- Only token owner can initiate transfer
- Cannot transfer to deployer address
- Cannot transfer to same address

### authenticate-and-record-usage
Validates access rights and records service usage.

Parameters:
- `service-identifier`: Name of the service being accessed (string-ascii 50)

Returns: Success boolean

Validations:
- Checks token ownership
- Verifies access has not expired
- Updates access records

### prolong-pool-access-period
Extends the duration of a subscription pool.

Parameters:
- `pool-identifier`: ID of the pool (uint)
- `extra-blocks`: Additional blocks to add (uint)

Returns: Success boolean

Restrictions: Only pool administrator can extend duration

### terminate-pool-operations
Deactivates a subscription pool.

Parameters:
- `pool-identifier`: ID of the pool (uint)

Returns: Success boolean

Restrictions: Only pool administrator can terminate

### modify-global-pool-parameters
Updates global platform parameters.

Parameters:
- `updated-base-cost`: New base membership cost (uint)
- `updated-maximum-capacity`: New maximum capacity (uint)

Returns: Success boolean

Restrictions: Only contract deployer can modify

## Read-Only Functions

### retrieve-membership-details
Returns detailed information about a membership token.

Parameters: `token-identifier` (uint)

### retrieve-pool-configuration
Returns configuration details for a subscription pool.

Parameters: `pool-identifier` (uint)

### validate-service-access
Checks if a user has valid access to a service.

Parameters:
- `account` (principal)
- `service-name` (string-ascii 50)

Returns: Boolean indicating access validity

### lookup-user-membership
Retrieves membership access record for a user and service.

Parameters:
- `account` (principal)
- `service-name` (string-ascii 50)

### fetch-token-owner
Returns the owner of a specific token.

Parameters: `token-identifier` (uint)

### get-current-token-counter
Returns the current token ID counter value.

### generate-metadata-uri
Generates a metadata URI for a token.

Parameters: `token-identifier` (uint)

Returns: Metadata URL string