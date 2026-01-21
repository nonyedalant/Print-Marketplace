# Digital 3D Model Marketplace with Integrated Printing Services

A decentralized platform built on the Stacks blockchain that enables creators to monetize 3D printable designs, buyers to purchase digital files with verified ownership, and service providers to offer physical printing services. The platform features automated royalty distribution, reputation systems, escrow-based transactions, and comprehensive order tracking.

## Overview

This smart contract provides a complete marketplace infrastructure for digital 3D models and printing services, combining digital asset management with physical manufacturing coordination. The platform handles end-to-end transactions from design listing to physical production, with built-in quality assurance through rating systems.

## Core Features

### For Design Creators
- List 3D printable designs with detailed metadata and preview images
- Set custom pricing for digital files
- Automatic royalty distribution on every sale
- Track purchase counts and customer ratings
- Update listing information and availability status
- Receive immediate payment upon purchase

### For Buyers
- Browse designs across multiple categories
- Verified ownership of purchased designs
- Access to IPFS-hosted design files after purchase
- Order printing services using owned designs
- Submit ratings for designs and service providers
- Transparent transaction history

### For Service Providers
- Create detailed business profiles
- Set hourly rates and service descriptions
- Manage order acceptance status
- Track completed jobs and customer ratings
- Update order status through workflow stages
- Receive payments after order completion

### Platform Features
- Automated commission collection (default 2.5%)
- Escrow-based payment processing
- Reputation system with averaged ratings
- Contract pause functionality for maintenance
- Revenue tracking and withdrawal system
- Comprehensive input validation and sanitization

## Technical Architecture

### Product Categories
The platform supports six predefined categories:
1. Electronics
2. Automotive
3. Home Goods
4. Toys and Games
5. Jewelry
6. Other

### Order Status Workflow
Orders progress through five distinct states:
1. Pending - Initial order placement
2. In Progress - Provider has accepted and begun work
3. Completed - Work finished and payment processed
4. Cancelled - Order cancelled by provider
5. Disputed - Conflict resolution required

### Transaction Types
The system handles two primary transaction types:
1. Design Purchase - Digital file sales with immediate ownership transfer
2. Printing Service - Physical manufacturing orders with multi-stage workflow

## Key Functions

### Design Management

**create-design-listing**
```clarity
(create-design-listing name details category-id price-amount file-hash preview-hash)
```
Creates a new design listing with validation of all inputs. Returns the new design ID.

**modify-design-listing**
```clarity
(modify-design-listing design-id name details price-amount available)
```
Updates existing design metadata. Only accessible by the original creator.

**buy-design**
```clarity
(buy-design design-id)
```
Purchases a design, transferring payment to creator and platform, and granting ownership to buyer.

### Service Provider Management

**create-provider-profile**
```clarity
(create-provider-profile business-name service-description geographic-location rate-per-hour)
```
Registers a new printing service provider with profile information.

**modify-provider-profile**
```clarity
(modify-provider-profile business-name service-description geographic-location rate-per-hour accepting-orders)
```
Updates provider profile and availability status.

### Order Processing

**order-custom-printing**
```clarity
(order-custom-printing provider estimated-cost project-details)
```
Creates a printing order without using a marketplace design.

**order-design-printing**
```clarity
(order-design-printing provider design-id estimated-cost project-details)
```
Creates a printing order using an owned marketplace design.

**change-order-status**
```clarity
(change-order-status order-id new-status)
```
Updates order progress. Only callable by the service provider.

**finalize-printing-payment**
```clarity
(finalize-printing-payment order-id)
```
Processes payment for in-progress orders, distributing funds to provider and platform.

### Rating System

**submit-design-rating**
```clarity
(submit-design-rating design-id rating-value)
```
Submits a rating (1-5) for a purchased design. Automatically updates average rating.

**submit-provider-rating**
```clarity
(submit-provider-rating provider order-id rating-value)
```
Submits a rating for a service provider after order completion.

### Administrative Functions

**toggle-contract-pause**
```clarity
(toggle-contract-pause pause-state)
```
Enables or disables all contract operations. Owner only.

**update-commission-rate**
```clarity
(update-commission-rate new-rate)
```
Adjusts platform fee percentage (maximum 10%). Owner only.

**withdraw-platform-revenue**
```clarity
(withdraw-platform-revenue withdrawal-amount)
```
Withdraws accumulated platform fees. Owner only.

## Read-Only Functions

- `get-pause-status` - Returns current operational state
- `get-commission-rate` - Returns current platform fee percentage
- `get-design-details` - Retrieves complete design listing data
- `get-provider-details` - Retrieves service provider profile
- `get-order-details` - Retrieves order transaction details
- `check-design-ownership` - Verifies buyer ownership of design
- `get-design-rating` - Retrieves buyer's rating for a design
- `get-provider-rating` - Retrieves buyer's rating for a provider
- `get-total-revenue` - Returns total accumulated platform fees

## Data Storage

### Design Listings
Stores comprehensive metadata including creator, pricing, category, file hashes, availability, purchase statistics, and ratings.

### Service Providers
Maintains business profiles with descriptions, location, pricing, availability, job statistics, and reputation scores.

### Order Records
Tracks all transactions with buyer/seller information, pricing, status, timestamps, and associated design IDs.

### Ownership Registry
Maps buyer principals to owned design IDs for access verification.

### Rating Maps
Stores individual ratings for designs and providers, preventing duplicate submissions.

## Security Features

- Input validation and sanitization for all string fields
- Ownership verification for all sensitive operations
- Prevention of self-purchase transactions
- Protection against duplicate ratings
- Escrow-based payment processing
- Authorization checks on all state-changing functions
- Maximum fee limits to protect users

## Error Codes

- 400: Invalid price or input
- 401: Unauthorized access
- 402: Insufficient funds
- 403: Self-purchase attempt
- 404: Resource not found
- 405: Invalid rating value
- 406: Order not completed
- 407: Already rated
- 408: Invalid input
- 409: Resource already exists
- 422: Invalid status
- 503: Contract paused

## Economic Model

The platform operates on a commission-based model with the following characteristics:

- Default platform fee: 2.5% (250 basis points)
- Maximum platform fee: 10% (1000 basis points)
- Revenue split: Automated distribution between creators/providers and platform
- Payment timing: Immediate for design purchases, escrow-based for printing orders
- No gas fees for buyers or sellers (handled by Stacks blockchain)

## Usage Examples

### Listing a Design
1. Prepare design files and upload to IPFS
2. Call `create-design-listing` with metadata and IPFS hashes
3. Design becomes immediately available for purchase

### Purchasing a Design
1. Browse available designs using `get-design-details`
2. Call `buy-design` with sufficient STX balance
3. Ownership is automatically granted
4. Access design files using returned IPFS hash

### Ordering Printing Services
1. Register as provider using `create-provider-profile`
2. Buyers search providers using `get-provider-details`
3. Buyer places order with `order-design-printing` or `order-custom-printing`
4. Provider updates status through workflow stages
5. Buyer finalizes payment with `finalize-printing-payment`
6. Both parties can submit ratings

## Best Practices

### For Creators
- Use descriptive names and detailed descriptions
- Provide high-quality preview images
- Price competitively based on complexity
- Respond to ratings and feedback
- Keep listings updated

### For Service Providers
- Maintain accurate business information
- Set realistic turnaround expectations
- Update order status promptly
- Communicate clearly with buyers
- Deliver quality work to maintain ratings

### For Buyers
- Verify design details before purchase
- Check provider ratings and reviews
- Provide clear project specifications
- Submit honest ratings after transactions
- Keep records of IPFS hashes for purchased designs

## Integration Considerations

### IPFS Integration
Design files and previews are stored on IPFS. Frontend applications should:
- Implement IPFS gateway access for file retrieval
- Provide upload functionality for creators
- Display preview images in marketplace interface
- Handle file downloads for purchased designs

### Frontend Requirements
- Wallet integration for STX transactions
- Design browsing and search functionality
- Provider directory and filtering
- Order tracking and status updates
- Rating submission interfaces
- Profile management pages

## Limitations

- String lengths capped at 64 characters for names, 256 for descriptions
- No built-in dispute resolution mechanism beyond status flags
- One rating per buyer per design/provider
- No refund functionality for completed transactions
- Contract pause affects all users simultaneously