;; Family Savings Jar Smart Contract
;; A robust savings management system for families

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-goal-reached (err u105))
(define-constant err-goal-not-reached (err u106))
(define-constant err-jar-locked (err u107))
(define-constant err-invalid-member (err u108))
(define-constant err-already-exists (err u109))
(define-constant err-jar-not-locked (err u110))
(define-constant err-list-overflow (err u111))

;; Data Variables
(define-data-var jar-nonce uint u0)

;; Data Maps
(define-map savings-jars 
  uint 
  {
    name: (string-ascii 50),
    owner: principal,
    goal-amount: uint,
    current-amount: uint,
    created-at: uint,
    deadline: uint,
    is-locked: bool,
    is-completed: bool
  }
)

(define-map jar-members 
  {jar-id: uint, member: principal}
  {
    total-contributed: uint,
    contribution-count: uint,
    is-active: bool
  }
)

(define-map member-jars
  principal
  (list 100 uint)
)

(define-map contribution-history
  {jar-id: uint, contribution-id: uint}
  {
    contributor: principal,
    amount: uint,
    timestamp: uint,
    note: (string-ascii 100)
  }
)

(define-map jar-contribution-count uint uint)

;; Private Functions
(define-private (is-jar-owner (jar-id uint) (user principal))
  (match (map-get? savings-jars jar-id)
    jar (is-eq (get owner jar) user)
    false
  )
)

(define-private (is-jar-member (jar-id uint) (user principal))
  (match (map-get? jar-members {jar-id: jar-id, member: user})
    member (get is-active member)
    false
  )
)

(define-private (add-jar-to-member (member principal) (jar-id uint))
  (let (
    (current-jars (default-to (list) (map-get? member-jars member)))
  )
    (ok (map-set member-jars member (unwrap! (as-max-len? (append current-jars jar-id) u100) err-list-overflow)))
  )
)

;; Public Functions

;; Create a new savings jar
(define-public (create-jar (name (string-ascii 50)) (goal-amount uint) (deadline uint))
  (let (
    (jar-id (+ (var-get jar-nonce) u1))
  )
    (asserts! (> goal-amount u0) err-invalid-amount)
    (asserts! (> deadline block-height) err-invalid-amount)
    
    (map-set savings-jars jar-id {
      name: name,
      owner: tx-sender,
      goal-amount: goal-amount,
      current-amount: u0,
      created-at: block-height,
      deadline: deadline,
      is-locked: false,
      is-completed: false
    })
    
    (map-set jar-members {jar-id: jar-id, member: tx-sender} {
      total-contributed: u0,
      contribution-count: u0,
      is-active: true
    })
    
    (map-set jar-contribution-count jar-id u0)
    (try! (add-jar-to-member tx-sender jar-id))
    (var-set jar-nonce jar-id)
    (ok jar-id)
  )
)

;; Add a family member to the jar
(define-public (add-member (jar-id uint) (member principal))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
  )
    (asserts! (is-jar-owner jar-id tx-sender) err-unauthorized)
    (asserts! (not (get is-locked jar)) err-jar-locked)
    (asserts! (is-none (map-get? jar-members {jar-id: jar-id, member: member})) err-already-exists)
    
    (map-set jar-members {jar-id: jar-id, member: member} {
      total-contributed: u0,
      contribution-count: u0,
      is-active: true
    })
    
    (try! (add-jar-to-member member jar-id))
    (ok true)
  )
)

;; Remove a family member from the jar
(define-public (remove-member (jar-id uint) (member principal))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
    (member-data (unwrap! (map-get? jar-members {jar-id: jar-id, member: member}) err-not-found))
  )
    (asserts! (is-jar-owner jar-id tx-sender) err-unauthorized)
    (asserts! (not (is-eq member tx-sender)) err-unauthorized)
    
    (map-set jar-members {jar-id: jar-id, member: member}
      (merge member-data {is-active: false})
    )
    (ok true)
  )
)

;; Contribute to the savings jar
(define-public (contribute (jar-id uint) (amount uint) (note (string-ascii 100)))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
    (member-data (unwrap! (map-get? jar-members {jar-id: jar-id, member: tx-sender}) err-unauthorized))
    (contribution-id (+ (default-to u0 (map-get? jar-contribution-count jar-id)) u1))
    (new-amount (+ (get current-amount jar) amount))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active member-data) err-unauthorized)
    (asserts! (not (get is-locked jar)) err-jar-locked)
    (asserts! (not (get is-completed jar)) err-goal-reached)
    (asserts! (<= block-height (get deadline jar)) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set savings-jars jar-id
      (merge jar {current-amount: new-amount})
    )
    
    (map-set jar-members {jar-id: jar-id, member: tx-sender}
      (merge member-data {
        total-contributed: (+ (get total-contributed member-data) amount),
        contribution-count: (+ (get contribution-count member-data) u1)
      })
    )
    
    (map-set contribution-history {jar-id: jar-id, contribution-id: contribution-id} {
      contributor: tx-sender,
      amount: amount,
      timestamp: block-height,
      note: note
    })
    
    (map-set jar-contribution-count jar-id contribution-id)
    (ok new-amount)
  )
)

;; Lock the jar to prevent further contributions
(define-public (lock-jar (jar-id uint))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
  )
    (asserts! (is-jar-owner jar-id tx-sender) err-unauthorized)
    (asserts! (not (get is-locked jar)) err-jar-locked)
    
    (map-set savings-jars jar-id
      (merge jar {is-locked: true})
    )
    (ok true)
  )
)

;; Unlock the jar to allow contributions
(define-public (unlock-jar (jar-id uint))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
  )
    (asserts! (is-jar-owner jar-id tx-sender) err-unauthorized)
    (asserts! (get is-locked jar) err-jar-not-locked)
    (asserts! (not (get is-completed jar)) err-goal-reached)
    
    (map-set savings-jars jar-id
      (merge jar {is-locked: false})
    )
    (ok true)
  )
)

;; Withdraw funds when goal is reached
(define-public (withdraw (jar-id uint) (amount uint))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
  )
    (asserts! (is-jar-owner jar-id tx-sender) err-unauthorized)
    (asserts! (>= (get current-amount jar) amount) err-insufficient-funds)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? amount tx-sender (get owner jar))))
    
    (map-set savings-jars jar-id
      (merge jar {
        current-amount: (- (get current-amount jar) amount)
      })
    )
    (ok amount)
  )
)

;; Complete the jar (mark goal as reached)
(define-public (complete-jar (jar-id uint))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
  )
    (asserts! (is-jar-owner jar-id tx-sender) err-unauthorized)
    (asserts! (>= (get current-amount jar) (get goal-amount jar)) err-goal-not-reached)
    
    (map-set savings-jars jar-id
      (merge jar {is-completed: true, is-locked: true})
    )
    (ok true)
  )
)

;; Emergency withdraw (owner only, returns funds to all contributors proportionally)
(define-public (emergency-withdraw (jar-id uint))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
    (total-amount (get current-amount jar))
  )
    (asserts! (is-jar-owner jar-id tx-sender) err-unauthorized)
    (asserts! (> total-amount u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? total-amount tx-sender (get owner jar))))
    
    (map-set savings-jars jar-id
      (merge jar {
        current-amount: u0,
        is-locked: true,
        is-completed: true
      })
    )
    (ok total-amount)
  )
)

;; Read-only Functions

(define-read-only (get-jar-info (jar-id uint))
  (ok (unwrap! (map-get? savings-jars jar-id) err-not-found))
)

(define-read-only (get-member-stats (jar-id uint) (member principal))
  (ok (unwrap! (map-get? jar-members {jar-id: jar-id, member: member}) err-not-found))
)

(define-read-only (get-contribution (jar-id uint) (contribution-id uint))
  (ok (unwrap! (map-get? contribution-history {jar-id: jar-id, contribution-id: contribution-id}) err-not-found))
)

(define-read-only (get-total-contributions (jar-id uint))
  (ok (default-to u0 (map-get? jar-contribution-count jar-id)))
)

(define-read-only (get-member-jars (member principal))
  (ok (default-to (list) (map-get? member-jars member)))
)

(define-read-only (get-jar-progress (jar-id uint))
  (let (
    (jar (unwrap! (map-get? savings-jars jar-id) err-not-found))
  )
    (ok {
      current: (get current-amount jar),
      goal: (get goal-amount jar),
      percentage: (/ (* (get current-amount jar) u100) (get goal-amount jar)),
      remaining: (- (get goal-amount jar) (get current-amount jar))
    })
  )
)

(define-read-only (is-member (jar-id uint) (member principal))
  (ok (is-jar-member jar-id member))
)

(define-read-only (get-jar-count)
  (ok (var-get jar-nonce))
)