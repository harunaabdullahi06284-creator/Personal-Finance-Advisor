;; title: expense-analyzer
;; version: 1.0.0
;; summary: Analyze spending patterns and identify savings opportunities
;; description: A comprehensive expense tracking and analysis system that helps users
;;              understand their spending habits and identify potential savings

;; constants
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-CATEGORY-EXISTS (err u409))
(define-constant MAX-CATEGORIES u50)
(define-constant MAX-EXPENSES-PER-CATEGORY u1000)

;; data vars
(define-data-var next-expense-id uint u1)
(define-data-var total-categories uint u0)

;; data maps
(define-map user-expenses
  { user: principal, category: (string-ascii 50) }
  {
    total-amount: uint,
    expense-count: uint,
    last-expense: uint,
    average-amount: uint
  }
)

(define-map expense-categories
  { category: (string-ascii 50) }
  {
    created-by: principal,
    total-users: uint,
    description: (string-ascii 200)
  }
)

(define-map user-monthly-budgets
  { user: principal, month: uint, year: uint }
  {
    total-budget: uint,
    total-spent: uint,
    categories: (list 20 (string-ascii 50))
  }
)

(define-map expense-records
  { user: principal, expense-id: uint }
  {
    amount: uint,
    category: (string-ascii 50),
    description: (string-ascii 200),
    timestamp: uint,
    month: uint,
    year: uint
  }
)

;; private functions
(define-private (calculate-average (total uint) (count uint))
  (if (> count u0)
    (/ total count)
    u0
  )
)

(define-private (get-current-month)
  (mod (/ (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))) u2628000) u12)
)

(define-private (get-current-year)
  (+ u2009 (/ (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))) u31536000))
)

(define-private (is-valid-category (category (string-ascii 50)))
  (and
    (> (len category) u0)
    (<= (len category) u50)
  )
)

(define-private (update-monthly-budget (user principal) (amount uint) (category (string-ascii 50)))
  (let (
    (current-month (get-current-month))
    (current-year (get-current-year))
    (budget-key { user: user, month: current-month, year: current-year })
    (current-budget (default-to
      { total-budget: u0, total-spent: u0, categories: (list) }
      (map-get? user-monthly-budgets budget-key)
    ))
  )
    (map-set user-monthly-budgets budget-key
      (merge current-budget {
        total-spent: (+ (get total-spent current-budget) amount)
      })
    )
  )
)

(define-private (is-high-expense (amount uint) (average uint))
  (> amount (* average u2))
)

(define-private (calculate-variance (amount uint) (average uint))
  (if (> amount average)
    (- amount average)
    (- average amount)
  )
)

;; public functions
(define-public (create-expense-category (category (string-ascii 50)) (description (string-ascii 200)))
  (begin
    (asserts! (is-valid-category category) ERR-INVALID-AMOUNT)
    (asserts! (is-none (map-get? expense-categories { category: category })) ERR-CATEGORY-EXISTS)
    (asserts! (< (var-get total-categories) MAX-CATEGORIES) ERR-INVALID-AMOUNT)
    
    (map-set expense-categories
      { category: category }
      {
        created-by: tx-sender,
        total-users: u0,
        description: description
      }
    )
    (var-set total-categories (+ (var-get total-categories) u1))
    (ok true)
  )
)

(define-public (record-expense (amount uint) (category (string-ascii 50)) (description (string-ascii 200)))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-category category) ERR-INVALID-AMOUNT)
    (asserts! (is-some (map-get? expense-categories { category: category })) ERR-NOT-FOUND)
    
    (let (
      (expense-id (var-get next-expense-id))
      (user tx-sender)
      (current-month (get-current-month))
      (current-year (get-current-year))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (user-category-key { user: user, category: category })
      (current-data (default-to
        { total-amount: u0, expense-count: u0, last-expense: u0, average-amount: u0 }
        (map-get? user-expenses user-category-key)
      ))
    )
      ;; Record the expense
      (map-set expense-records
        { user: user, expense-id: expense-id }
        {
          amount: amount,
          category: category,
          description: description,
          timestamp: current-time,
          month: current-month,
          year: current-year
        }
      )
      
      ;; Update user expense summary
      (let (
        (new-total (+ (get total-amount current-data) amount))
        (new-count (+ (get expense-count current-data) u1))
      )
        (map-set user-expenses user-category-key
          {
            total-amount: new-total,
            expense-count: new-count,
            last-expense: amount,
            average-amount: (calculate-average new-total new-count)
          }
        )
      )
      
      ;; Update monthly budget tracking
      (update-monthly-budget user amount category)
      
      ;; Increment expense ID
      (var-set next-expense-id (+ expense-id u1))
      (ok expense-id)
    )
  )
)

(define-public (set-monthly-budget (budget uint) (month uint) (year uint))
  (begin
    (asserts! (> budget u0) ERR-INVALID-AMOUNT)
    (asserts! (<= month u12) ERR-INVALID-AMOUNT)
    (asserts! (>= month u1) ERR-INVALID-AMOUNT)
    
    (let (
      (budget-key { user: tx-sender, month: month, year: year })
      (current-budget (default-to
        { total-budget: u0, total-spent: u0, categories: (list) }
        (map-get? user-monthly-budgets budget-key)
      ))
    )
      (map-set user-monthly-budgets budget-key
        (merge current-budget { total-budget: budget })
      )
      (ok true)
    )
  )
)

;; read only functions
(define-read-only (get-user-expenses (user principal) (category (string-ascii 50)))
  (map-get? user-expenses { user: user, category: category })
)

(define-read-only (get-expense-record (user principal) (expense-id uint))
  (map-get? expense-records { user: user, expense-id: expense-id })
)

(define-read-only (get-category-info (category (string-ascii 50)))
  (map-get? expense-categories { category: category })
)

(define-read-only (get-monthly-budget (user principal) (month uint) (year uint))
  (map-get? user-monthly-budgets { user: user, month: month, year: year })
)

(define-read-only (calculate-savings-opportunity (user principal) (category (string-ascii 50)))
  (match (map-get? user-expenses { user: user, category: category })
    expense-data
    (let (
      (avg-amount (get average-amount expense-data))
      (last-expense (get last-expense expense-data))
      (total-amount (get total-amount expense-data))
      (expense-count (get expense-count expense-data))
      (variance (calculate-variance last-expense avg-amount))
    )
      (some {
        category: category,
        average-expense: avg-amount,
        last-expense: last-expense,
        total-spent: total-amount,
        expense-frequency: expense-count,
        variance: variance,
        potential-savings: (if (> last-expense avg-amount)
                            (- last-expense avg-amount)
                            u0),
        recommendation: (if (is-high-expense last-expense avg-amount)
                          "Consider reviewing this high expense"
                          "Spending within normal range")
      })
    )
    none
  )
)

(define-read-only (get-total-categories)
  (var-get total-categories)
)

(define-read-only (get-budget-status (user principal) (month uint) (year uint))
  (match (map-get? user-monthly-budgets { user: user, month: month, year: year })
    budget-data
    (let (
      (total-budget (get total-budget budget-data))
      (total-spent (get total-spent budget-data))
      (remaining (if (>= total-spent total-budget) u0 (- total-budget total-spent)))
      (percentage-used (if (> total-budget u0) (/ (* total-spent u100) total-budget) u0))
    )
      (some {
        total-budget: total-budget,
        total-spent: total-spent,
        remaining: remaining,
        percentage-used: percentage-used,
        status: (if (>= percentage-used u100)
                  "Over budget"
                  (if (>= percentage-used u80)
                    "Approaching limit"
                    "Within budget"))
      })
    )
    none
  )
)

(define-read-only (analyze-spending-pattern (user principal) (category (string-ascii 50)))
  (match (map-get? user-expenses { user: user, category: category })
    expense-data
    (let (
      (avg-amount (get average-amount expense-data))
      (total-amount (get total-amount expense-data))
      (expense-count (get expense-count expense-data))
      (last-expense (get last-expense expense-data))
    )
      (some {
        category: category,
        total-expenses: expense-count,
        total-amount: total-amount,
        average-per-transaction: avg-amount,
        last-transaction: last-expense,
        spending-trend: (if (> last-expense avg-amount) "increasing" "stable"),
        category-impact: (if (> expense-count u10) "high-frequency" "low-frequency")
      })
    )
    none
  )
)
