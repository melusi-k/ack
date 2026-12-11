Product Requirements Document (PRD): Ackermans iOS MVP

1. Overview
The Ackermans iOS MVP is a native mobile application designed to replicate the core e-commerce functionality of www.ackermans.co.za. Powered by the Shopify Storefront API, the app will provide customers with a seamless, real-time shopping experience on iOS.

2. Objectives
Deliver a fast, native iOS browsing and checkout experience.
Establish real-time synchronization with the existing Shopify backend for products, pricing, and inventory.
Enable secure, frictionless checkout via native integrations.

3. Core Features (MVP Scope)
PRODUCT FEED & CATALOG
Integration: Fetch product listings, collections, variants, and pricing via the Shopify Storefront API.
Search & Filtering: Allow users to search products and filter by category, size, price, and availability.
Product Details: Display high-resolution product imagery, descriptions, size selectors, and real-time stock availability.
CART & CHECKOUT
Cart Management: Add, update, and remove items locally and sync with Shopify checkout sessions.
Checkout Flow: Native checkout integration supporting Shopify Payments and Stripe.
Guest & Account Access: Support guest checkout and customer account login for order history tracking.
REAL-TIME SYNCHRONIZATION
Inventory Updates: Utilize webhooks and periodic API polling to ensure inventory levels and pricing remain accurate without requiring app updates.

4. Technical Requirements
Platform: iOS (Swift / SwiftUI).
Backend: Shopify Storefront API (GraphQL).
Authentication: Storefront API access tokens with required unauthenticated read/write scopes.
