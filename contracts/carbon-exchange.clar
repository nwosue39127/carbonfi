;; CarbonFi - Decentralized Carbon Exchange
;; A comprehensive platform for trading verified carbon offset credits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-listing-not-active (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-payment-failed (err u108))
(define-constant err-invalid-listing (err u109))
(define-constant err-self-transfer (err u110))

;; Data Variables
(define-data-var next-project-id uint u1)
(define-data-var next-listing-id uint u1)
(define-data-var next-retirement-id uint u1)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% in basis points
(define-data-var total-credits-issued uint u0)
(define-data-var total-credits-retired uint u0)
(define-data-var total-volume-traded uint u0)

;; Data Maps

;; Project information storage
(define-map projects
  { project-id: uint }
  {
    name: (string-ascii 100),
    issuer: principal,
    verification-standard: (string-ascii 50),
    country: (string-ascii 50),
    vintage-year: uint,
    total-supply: uint,
    issued-supply: uint,
    active: bool,
    registration-block: uint
  }
)

;; Credit balances by holder and project
(define-map credit-balances
  { holder: principal, project-id: uint }
  { balance: uint }
)

;; Marketplace listings
(define-map listings
  { listing-id: uint }
  {
    seller: principal,
    project-id: uint,
    amount: uint,
    price-per-credit: uint,
    active: bool,
    created-block: uint
  }
)

;; Retirement records
(define-map retirements
  { retirement-id: uint }
  {
    holder: principal,
    project-id: uint,
    amount: uint,
    reason: (string-ascii 200),
    retirement-block: uint
  }
)

;; Project ownership tracking
(define-map project-issuers
  { issuer: principal, project-id: uint }
  { authorized: bool }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-purchased: uint,
    total-sold: uint,
    total-retired: uint,
    active-listings: uint
  }
)

;; Private Functions

(define-private (get-balance-or-default (holder principal) (project-id uint))
  (default-to u0 
    (get balance (map-get? credit-balances { holder: holder, project-id: project-id }))
  )
)

(define-private (update-user-stats (user principal) (purchased uint) (sold uint) (retired uint) (listing-delta int))
  (let
    (
      (current-stats (default-to 
        { total-purchased: u0, total-sold: u0, total-retired: u0, active-listings: u0 }
        (map-get? user-stats { user: user })
      ))
      (new-active-listings (if (>= listing-delta 0)
        (+ (get active-listings current-stats) (to-uint listing-delta))
        (- (get active-listings current-stats) (to-uint (* listing-delta -1)))
      ))
    )
    (map-set user-stats
      { user: user }
      {
        total-purchased: (+ (get total-purchased current-stats) purchased),
        total-sold: (+ (get total-sold current-stats) sold),
        total-retired: (+ (get total-retired current-stats) retired),
        active-listings: new-active-listings
      }
    )
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u10000)
)

;; Public Functions

;; Register a new carbon offset project
(define-public (register-project 
  (name (string-ascii 100))
  (verification-standard (string-ascii 50))
  (country (string-ascii 50))
  (vintage-year uint)
  (total-supply uint)
)
  (let
    (
      (project-id (var-get next-project-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> total-supply u0) err-invalid-amount)
    
    (map-set projects
      { project-id: project-id }
      {
        name: name,
        issuer: tx-sender,
        verification-standard: verification-standard,
        country: country,
        vintage-year: vintage-year,
        total-supply: total-supply,
        issued-supply: u0,
        active: true,
        registration-block: stacks-block-height
      }
    )
    
    (map-set project-issuers
      { issuer: tx-sender, project-id: project-id }
      { authorized: true }
    )
    
    (var-set next-project-id (+ project-id u1))
    (ok project-id)
  )
)

;; Issue credits for a registered project
(define-public (issue-credits (project-id uint) (recipient principal) (amount uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (current-balance (get-balance-or-default recipient project-id))
      (new-issued (+ (get issued-supply project) amount))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active project) err-not-found)
    (asserts! (<= new-issued (get total-supply project)) err-invalid-amount)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set credit-balances
      { holder: recipient, project-id: project-id }
      { balance: (+ current-balance amount) }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project { issued-supply: new-issued })
    )
    
    (var-set total-credits-issued (+ (var-get total-credits-issued) amount))
    (ok true)
  )
)

;; List credits for sale on the marketplace
(define-public (list-credits (project-id uint) (amount uint) (price-per-credit uint))
  (let
    (
      (listing-id (var-get next-listing-id))
      (seller-balance (get-balance-or-default tx-sender project-id))
    )
    (asserts! (>= seller-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> price-per-credit u0) err-invalid-price)
    (asserts! (is-some (map-get? projects { project-id: project-id })) err-not-found)
    
    (map-set credit-balances
      { holder: tx-sender, project-id: project-id }
      { balance: (- seller-balance amount) }
    )
    
    (map-set listings
      { listing-id: listing-id }
      {
        seller: tx-sender,
        project-id: project-id,
        amount: amount,
        price-per-credit: price-per-credit,
        active: true,
        created-block: stacks-block-height
      }
    )
    
    (update-user-stats tx-sender u0 u0 u0 1)
    (var-set next-listing-id (+ listing-id u1))
    (ok listing-id)
  )
)

;; Cancel an active listing
(define-public (cancel-listing (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings { listing-id: listing-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller listing)) err-unauthorized)
    (asserts! (get active listing) err-listing-not-active)
    
    (let
      (
        (current-balance (get-balance-or-default tx-sender (get project-id listing)))
      )
      (map-set credit-balances
        { holder: tx-sender, project-id: (get project-id listing) }
        { balance: (+ current-balance (get amount listing)) }
      )
    )
    
    (map-set listings
      { listing-id: listing-id }
      (merge listing { active: false })
    )
    
    (update-user-stats tx-sender u0 u0 u0 -1)
    (ok true)
  )
)

;; Purchase credits from a listing
(define-public (buy-credits (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings { listing-id: listing-id }) err-not-found))
      (total-cost (* (get amount listing) (get price-per-credit listing)))
      (platform-fee (calculate-platform-fee total-cost))
      (seller-payment (- total-cost platform-fee))
      (buyer-balance (get-balance-or-default tx-sender (get project-id listing)))
    )
    (asserts! (get active listing) err-listing-not-active)
    (asserts! (not (is-eq tx-sender (get seller listing))) err-unauthorized)
    
    ;; Transfer payment to seller
    (unwrap! (stx-transfer? seller-payment tx-sender (get seller listing)) err-payment-failed)
    
    ;; Transfer platform fee to contract owner
    (unwrap! (stx-transfer? platform-fee tx-sender contract-owner) err-payment-failed)
    
    ;; Update buyer balance
    (map-set credit-balances
      { holder: tx-sender, project-id: (get project-id listing) }
      { balance: (+ buyer-balance (get amount listing)) }
    )
    
    ;; Mark listing as inactive
    (map-set listings
      { listing-id: listing-id }
      (merge listing { active: false })
    )
    
    ;; Update statistics
    (update-user-stats tx-sender (get amount listing) u0 u0 0)
    (update-user-stats (get seller listing) u0 (get amount listing) u0 -1)
    (var-set total-volume-traded (+ (var-get total-volume-traded) (get amount listing)))
    
    (ok true)
  )
)

;; Transfer credits to another address
(define-public (transfer-credits (project-id uint) (amount uint) (recipient principal))
  (let
    (
      (sender-balance (get-balance-or-default tx-sender project-id))
      (recipient-balance (get-balance-or-default recipient project-id))
    )
    (asserts! (not (is-eq tx-sender recipient)) err-self-transfer)
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some (map-get? projects { project-id: project-id })) err-not-found)
    
    (map-set credit-balances
      { holder: tx-sender, project-id: project-id }
      { balance: (- sender-balance amount) }
    )
    
    (map-set credit-balances
      { holder: recipient, project-id: project-id }
      { balance: (+ recipient-balance amount) }
    )
    
    (ok true)
  )
)

;; Retire credits permanently
(define-public (retire-credits (project-id uint) (amount uint) (reason (string-ascii 200)))
  (let
    (
      (retirement-id (var-get next-retirement-id))
      (holder-balance (get-balance-or-default tx-sender project-id))
    )
    (asserts! (>= holder-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some (map-get? projects { project-id: project-id })) err-not-found)
    
    (map-set credit-balances
      { holder: tx-sender, project-id: project-id }
      { balance: (- holder-balance amount) }
    )
    
    (map-set retirements
      { retirement-id: retirement-id }
      {
        holder: tx-sender,
        project-id: project-id,
        amount: amount,
        reason: reason,
        retirement-block: stacks-block-height
      }
    )
    
    (update-user-stats tx-sender u0 u0 amount 0)
    (var-set next-retirement-id (+ retirement-id u1))
    (var-set total-credits-retired (+ (var-get total-credits-retired) amount))
    (ok retirement-id)
  )
)

;; Administrative function to update platform fee
(define-public (set-platform-fee (new-fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percentage u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-percentage new-fee-percentage)
    (ok true)
  )
)

;; Administrative function to deactivate a project
(define-public (deactivate-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set projects
      { project-id: project-id }
      (merge project { active: false })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get credit balance for a holder
(define-read-only (get-balance (holder principal) (project-id uint))
  (ok (get-balance-or-default holder project-id))
)

;; Get project information
(define-read-only (get-project-info (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

;; Get listing details
(define-read-only (get-listing (listing-id uint))
  (ok (map-get? listings { listing-id: listing-id }))
)

;; Get retirement record
(define-read-only (get-retirement (retirement-id uint))
  (ok (map-get? retirements { retirement-id: retirement-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-projects: (- (var-get next-project-id) u1),
    total-credits-issued: (var-get total-credits-issued),
    total-credits-retired: (var-get total-credits-retired),
    total-volume-traded: (var-get total-volume-traded),
    active-listings: (- (var-get next-listing-id) u1),
    platform-fee: (var-get platform-fee-percentage)
  })
)

;; Get current platform fee percentage
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

;; Check if a project exists and is active
(define-read-only (is-project-active (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get active project))
    (ok false)
  )
)

;; Get total supply for a project
(define-read-only (get-project-supply (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok { 
      total-supply: (get total-supply project),
      issued-supply: (get issued-supply project),
      available: (- (get total-supply project) (get issued-supply project))
    })
    err-not-found
  )
)

;; title: carbon-exchange
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

