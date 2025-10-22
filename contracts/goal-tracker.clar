;; title: goal-tracker
;; version: 1.0.0
;; summary: Track financial goals and suggest actionable steps
;; description: A comprehensive goal management system that helps users set, track,
;;              and achieve their financial objectives with milestone tracking

;; constants
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-GOAL-EXISTS (err u409))
(define-constant ERR-GOAL-COMPLETED (err u410))
(define-constant ERR-INVALID-DEADLINE (err u411))
(define-constant MAX-GOALS-PER-USER u20)
(define-constant MAX-MILESTONES-PER-GOAL u10)

;; data vars
(define-data-var next-goal-id uint u1)
(define-data-var next-milestone-id uint u1)
(define-data-var total-active-goals uint u0)

;; data maps
(define-map financial-goals
  { user: principal, goal-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    target-amount: uint,
    current-amount: uint,
    deadline: uint,
    created-at: uint,
    status: (string-ascii 20),
    category: (string-ascii 50),
    priority: uint
  }
)

(define-map goal-milestones
  { goal-id: uint, milestone-id: uint }
  {
    title: (string-ascii 100),
    target-amount: uint,
    achieved: bool,
    achieved-at: (optional uint),
    reward: (optional (string-ascii 200))
  }
)

(define-map user-goal-stats
  { user: principal }
  {
    total-goals: uint,
    completed-goals: uint,
    active-goals: uint,
    total-saved: uint,
    success-rate: uint
  }
)

(define-map goal-progress-history
  { user: principal, goal-id: uint, entry-id: uint }
  {
    amount-added: uint,
    timestamp: uint,
    description: (optional (string-ascii 200)),
    running-total: uint
  }
)

(define-map goal-categories
  { category: (string-ascii 50) }
  {
    description: (string-ascii 200),
    total-goals: uint,
    avg-completion-time: uint
  }
)

;; private functions
(define-private (calculate-completion-percentage (current uint) (target uint))
  (if (> target u0)
    (let ((percentage (/ (* current u100) target)))
      (if (> percentage u100) u100 percentage)
    )
    u0
  )
)

(define-private (calculate-days-remaining (deadline uint))
  (let (
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (if (> deadline current-time)
      (/ (- deadline current-time) u86400)
      u0
    )
  )
)

(define-private (is-goal-overdue (deadline uint))
  (let (
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (> current-time deadline)
  )
)

(define-private (calculate-required-daily-saving (current uint) (target uint) (days-left uint))
  (if (and (> days-left u0) (> target current))
    (/ (- target current) days-left)
    u0
  )
)

(define-private (update-user-stats (user principal) (goal-completed bool))
  (let (
    (current-stats (default-to
      { total-goals: u0, completed-goals: u0, active-goals: u0, total-saved: u0, success-rate: u0 }
      (map-get? user-goal-stats { user: user })
    ))
    (new-completed (if goal-completed (+ (get completed-goals current-stats) u1) (get completed-goals current-stats)))
    (new-total (+ (get total-goals current-stats) u1))
  )
    (map-set user-goal-stats { user: user }
      (merge current-stats {
        total-goals: new-total,
        completed-goals: new-completed,
        success-rate: (if (> new-total u0) (/ (* new-completed u100) new-total) u0)
      })
    )
  )
)

(define-private (create-milestone (goal-id uint) (title (string-ascii 100)) (target-amount uint))
  (let (
    (milestone-id (var-get next-milestone-id))
  )
    (map-set goal-milestones
      { goal-id: goal-id, milestone-id: milestone-id }
      {
        title: title,
        target-amount: target-amount,
        achieved: false,
        achieved-at: none,
        reward: none
      }
    )
    (var-set next-milestone-id (+ milestone-id u1))
    milestone-id
  )
)

(define-private (check-milestone-completion (goal-id uint) (current-amount uint))
  (begin
    ;; This would iterate through milestones and mark as achieved
    ;; For simplicity, we'll handle this in the public functions
    true
  )
)

;; public functions
(define-public (create-goal 
    (title (string-ascii 100)) 
    (description (string-ascii 500)) 
    (target-amount uint) 
    (deadline uint)
    (category (string-ascii 50))
    (priority uint))
  (begin
    (asserts! (> target-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> deadline (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))) ERR-INVALID-DEADLINE)
    (asserts! (<= priority u5) ERR-INVALID-AMOUNT)
    
    (let (
      (goal-id (var-get next-goal-id))
      (user tx-sender)
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
      ;; Create the goal
      (map-set financial-goals
        { user: user, goal-id: goal-id }
        {
          title: title,
          description: description,
          target-amount: target-amount,
          current-amount: u0,
          deadline: deadline,
          created-at: current-time,
          status: "active",
          category: category,
          priority: priority
        }
      )
      
      ;; Update category stats
      (let (
        (category-stats (default-to
          { description: "", total-goals: u0, avg-completion-time: u0 }
          (map-get? goal-categories { category: category })
        ))
      )
        (map-set goal-categories { category: category }
          (merge category-stats {
            total-goals: (+ (get total-goals category-stats) u1)
          })
        )
      )
      
      ;; Update user stats
      (update-user-stats user false)
      
      ;; Create default milestones
      (create-milestone goal-id "25% Progress" (/ target-amount u4))
      (create-milestone goal-id "50% Progress" (/ target-amount u2))
      (create-milestone goal-id "75% Progress" (/ (* target-amount u3) u4))
      
      ;; Increment counters
      (var-set next-goal-id (+ goal-id u1))
      (var-set total-active-goals (+ (var-get total-active-goals) u1))
      
      (ok goal-id)
    )
  )
)

(define-public (add-progress (goal-id uint) (amount uint) (description (optional (string-ascii 200))))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (let (
      (user tx-sender)
      (goal-key { user: user, goal-id: goal-id })
    )
      (match (map-get? financial-goals goal-key)
        goal-data
        (begin
          (asserts! (is-eq (get status goal-data) "active") ERR-GOAL-COMPLETED)
          
          (let (
            (new-amount (+ (get current-amount goal-data) amount))
            (target (get target-amount goal-data))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
          )
            ;; Update goal progress
            (map-set financial-goals goal-key
              (merge goal-data {
                current-amount: new-amount,
                status: (if (>= new-amount target) "completed" "active")
              })
            )
            
            ;; Record progress entry
            (map-set goal-progress-history
              { user: user, goal-id: goal-id, entry-id: current-time }
              {
                amount-added: amount,
                timestamp: current-time,
                description: description,
                running-total: new-amount
              }
            )
            
            ;; Check milestone completion
            (check-milestone-completion goal-id new-amount)
            
            ;; Update user stats if goal completed
            (if (>= new-amount target)
              (begin
                (update-user-stats user true)
                (var-set total-active-goals (- (var-get total-active-goals) u1))
              )
              true
            )
            
            (ok new-amount)
          )
        )
        ERR-NOT-FOUND
      )
    )
  )
)

(define-public (update-goal-priority (goal-id uint) (new-priority uint))
  (begin
    (asserts! (<= new-priority u5) ERR-INVALID-AMOUNT)
    
    (let (
      (user tx-sender)
      (goal-key { user: user, goal-id: goal-id })
    )
      (match (map-get? financial-goals goal-key)
        goal-data
        (begin
          (map-set financial-goals goal-key
            (merge goal-data { priority: new-priority })
          )
          (ok true)
        )
        ERR-NOT-FOUND
      )
    )
  )
)

(define-public (mark-milestone-achieved (goal-id uint) (milestone-id uint) (reward (optional (string-ascii 200))))
  (let (
    (milestone-key { goal-id: goal-id, milestone-id: milestone-id })
  )
    (match (map-get? goal-milestones milestone-key)
      milestone-data
      (begin
        (asserts! (not (get achieved milestone-data)) ERR-GOAL-COMPLETED)
        
        (map-set goal-milestones milestone-key
          (merge milestone-data {
            achieved: true,
            achieved-at: (some (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))),
            reward: reward
          })
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;; read only functions
(define-read-only (get-goal (user principal) (goal-id uint))
  (map-get? financial-goals { user: user, goal-id: goal-id })
)

(define-read-only (get-goal-milestone (goal-id uint) (milestone-id uint))
  (map-get? goal-milestones { goal-id: goal-id, milestone-id: milestone-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-goal-stats { user: user })
)

(define-read-only (calculate-goal-progress (user principal) (goal-id uint))
  (match (map-get? financial-goals { user: user, goal-id: goal-id })
    goal-data
    (let (
      (current (get current-amount goal-data))
      (target (get target-amount goal-data))
      (deadline (get deadline goal-data))
      (days-left (calculate-days-remaining deadline))
      (completion-pct (calculate-completion-percentage current target))
      (is-overdue (is-goal-overdue deadline))
      (required-daily (calculate-required-daily-saving current target days-left))
    )
      (some {
        goal-id: goal-id,
        current-amount: current,
        target-amount: target,
        completion-percentage: completion-pct,
        days-remaining: days-left,
        is-overdue: is-overdue,
        required-daily-saving: required-daily,
        status: (get status goal-data),
        priority: (get priority goal-data)
      })
    )
    none
  )
)

(define-read-only (get-actionable-steps (user principal) (goal-id uint))
  (match (map-get? financial-goals { user: user, goal-id: goal-id })
    goal-data
    (let (
      (current (get current-amount goal-data))
      (target (get target-amount goal-data))
      (deadline (get deadline goal-data))
      (days-left (calculate-days-remaining deadline))
      (completion-pct (calculate-completion-percentage current target))
      (required-daily (calculate-required-daily-saving current target days-left))
    )
      (some {
        goal-id: goal-id,
        next-milestone: (/ target u4), ;; Next 25% milestone
        recommended-monthly-saving: (* required-daily u30),
        urgency-level: (if (< days-left u30) "high" (if (< days-left u90) "medium" "low")),
        primary-action: (if (< completion-pct u25) "Set up automatic savings transfer" "Increase monthly contribution"),
        secondary-action: (if (< days-left u60) "Consider additional income sources" "Review and optimize expenses"),
        timeline-action: (if (> required-daily u100) "Reassess goal timeline" "Stay on current track"),
        motivation-message: (if (> completion-pct u75) 
                              "You're almost there! Keep going!" 
                              "Every step counts towards your goal!")
      })
    )
    none
  )
)

(define-read-only (get-category-stats (category (string-ascii 50)))
  (map-get? goal-categories { category: category })
)

(define-read-only (get-total-active-goals)
  (var-get total-active-goals)
)

(define-read-only (analyze-goal-performance (user principal))
  (match (map-get? user-goal-stats { user: user })
    user-stats
    (let (
      (success-rate (get success-rate user-stats))
      (total-goals (get total-goals user-stats))
      (completed-goals (get completed-goals user-stats))
      (active-goals (get active-goals user-stats))
    )
      (some {
        total-goals-created: total-goals,
        goals-completed: completed-goals,
        goals-active: active-goals,
        success-rate: success-rate,
        performance-level: (if (> success-rate u80) "excellent" 
                             (if (> success-rate u60) "good" 
                               (if (> success-rate u40) "average" "needs-improvement"))),
        recommendation: (if (< success-rate u50)
                          "Consider setting smaller, more achievable goals"
                          "Keep up the great work on your financial goals!")
      })
    )
    none
  )
)
