;; Performance Analyzer Smart Contract
;; Module to analyze progress and recommend adjustments

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u501))
(define-constant ERR_USER_NOT_FOUND (err u502))
(define-constant ERR_INVALID_DATA (err u503))
(define-constant ERR_ANALYSIS_ERROR (err u504))

;; Performance metrics constants
(define-constant MIN_PERFORMANCE_SCORE u0)
(define-constant MAX_PERFORMANCE_SCORE u100)
(define-constant EXCELLENT_THRESHOLD u90)
(define-constant GOOD_THRESHOLD u70)
(define-constant AVERAGE_THRESHOLD u50)

;; Data Variables
(define-data-var analysis-counter uint u0)
(define-data-var total-tracked-users uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; User performance metrics
(define-map user-performance
    principal
    {
        total-workouts: uint,
        total-duration: uint,
        total-calories-burned: uint,
        average-intensity: uint,
        consistency-score: uint,
        strength-improvement: uint,
        cardio-improvement: uint,
        flexibility-improvement: uint,
        current-streak: uint,
        longest-streak: uint,
        last-workout: uint,
        performance-trend: uint, ;; 1=improving, 2=stable, 3=declining
        is-active: bool
    }
)

;; Performance analysis reports
(define-map performance-analyses
    { user: principal, analysis-id: uint }
    {
        analysis-date: uint,
        overall-score: uint,
        strengths: (list 5 (string-ascii 50)),
        areas-for-improvement: (list 5 (string-ascii 50)),
        recommendations: (list 10 (string-ascii 100)),
        predicted-improvements: (list 5 (string-ascii 50)),
        next-milestone: (string-ascii 100),
        confidence-level: uint,
        analysis-summary: (string-ascii 500)
    }
)

;; Achievement tracking
(define-map user-achievements
    { user: principal, achievement-id: uint }
    {
        achievement-type: uint, ;; 1=streak, 2=weight-loss, 3=strength, etc
        title: (string-ascii 100),
        description: (string-ascii 200),
        earned-at: uint,
        milestone-value: uint,
        category: (string-ascii 30),
        is-featured: bool
    }
)

;; Performance goals and targets
(define-map performance-goals
    { user: principal, goal-id: uint }
    {
        goal-type: uint, ;; 1=weight, 2=strength, 3=endurance, 4=consistency
        target-value: uint,
        current-value: uint,
        start-date: uint,
        target-date: uint,
        progress-percentage: uint,
        is-achieved: bool,
        is-active: bool
    }
)

;; Workout intensity tracking
(define-map workout-intensity
    { user: principal, workout-date: uint }
    {
        perceived-exertion: uint, ;; 1-10 scale
        heart-rate-avg: uint,
        heart-rate-max: uint,
        calories-per-minute: uint,
        difficulty-completed: uint,
        recovery-time: uint,
        energy-after: uint,
        soreness-level: uint
    }
)

;; Performance trends and patterns
(define-map performance-trends
    principal
    {
        weekly-averages: (list 12 uint), ;; Last 12 weeks
        monthly-totals: (list 6 uint), ;; Last 6 months
        improvement-rate: uint,
        plateau-periods: uint,
        peak-performance-date: uint,
        seasonal-patterns: (list 4 uint), ;; Quarterly performance
        preferred-workout-days: (list 7 bool),
        optimal-workout-time: uint,
        trend-direction: uint ;; 1=up, 2=stable, 3=down
    }
)

;; Comparative analysis
(define-map peer-comparisons
    principal
    {
        age-group-ranking: uint,
        fitness-level-ranking: uint,
        similar-users-count: uint,
        percentile-score: uint,
        areas-above-average: (list 5 (string-ascii 30)),
        areas-below-average: (list 5 (string-ascii 30)),
        comparison-date: uint
    }
)

;; Private Functions

;; Calculate overall performance score
(define-private (calculate-performance-score (user principal))
    (match (map-get? user-performance user)
        performance
        (let
            (
                (consistency (get consistency-score performance))
                (strength (get strength-improvement performance))
                (cardio (get cardio-improvement performance))
                (flexibility (get flexibility-improvement performance))
            )
            (/ (+ consistency strength cardio flexibility) u4)
        )
        u0
    )
)

;; Determine performance trend
(define-private (analyze-performance-trend (recent-scores (list 4 uint)))
    (let
        (
            (first (unwrap-panic (element-at recent-scores u0)))
            (last (unwrap-panic (element-at recent-scores u3)))
        )
        (if (> last (+ first u10))
            u1 ;; Improving
            (if (> first (+ last u10))
                u3 ;; Declining
                u2 ;; Stable
            )
        )
    )
)

;; Generate personalized recommendations
(define-private (generate-recommendations (performance-score uint) (trend uint))
    (if (< performance-score AVERAGE_THRESHOLD)
        (list 
            "Focus on consistency - aim for 3 workouts per week"
            "Start with lower intensity exercises"
            "Gradually increase workout duration"
            "Consider working with a trainer"
            "Track your progress daily"
        )
        (if (< performance-score GOOD_THRESHOLD)
            (list
                "Increase workout intensity gradually"
                "Add variety to your routine"
                "Focus on weak areas identified in analysis"
                "Set specific, measurable goals"
                "Consider cross-training activities"
            )
            (list
                "Maintain current routine with minor adjustments"
                "Challenge yourself with advanced exercises"
                "Consider competing or setting ambitious goals"
                "Help mentor other fitness enthusiasts"
                "Explore new fitness disciplines"
            )
        )
    )
)

;; Public Functions

;; Initialize user performance tracking
(define-public (initialize-performance-tracking (user principal))
    (begin
        (asserts! (var-get contract-active) ERR_NOT_AUTHORIZED)
        
        ;; Update total tracked users if new
        (if (is-none (map-get? user-performance user))
            (var-set total-tracked-users (+ (var-get total-tracked-users) u1))
            true
        )
        
        (map-set user-performance user
            {
                total-workouts: u0,
                total-duration: u0,
                total-calories-burned: u0,
                average-intensity: u0,
                consistency-score: u0,
                strength-improvement: u0,
                cardio-improvement: u0,
                flexibility-improvement: u0,
                current-streak: u0,
                longest-streak: u0,
                last-workout: u0,
                performance-trend: u2, ;; Start as stable
                is-active: true
            }
        )
        
        (ok "Performance tracking initialized")
    )
)

;; Record workout performance data
(define-public (record-workout-performance 
    (user principal)
    (duration uint)
    (calories-burned uint)
    (intensity uint)
    (perceived-exertion uint)
    (heart-rate-avg uint)
    (energy-after uint)
)
    (let
        (
            (current-performance (unwrap! (map-get? user-performance user) ERR_USER_NOT_FOUND))
            (workout-date (/ stacks-block-height u144)) ;; Approximate daily blocks
        )
        (asserts! (and (>= intensity u1) (<= intensity u10)) ERR_INVALID_DATA)
        (asserts! (and (>= perceived-exertion u1) (<= perceived-exertion u10)) ERR_INVALID_DATA)
        (asserts! (get is-active current-performance) ERR_NOT_AUTHORIZED)
        
        ;; Update performance metrics
        (let
            (
                (new-total-workouts (+ (get total-workouts current-performance) u1))
                (new-total-duration (+ (get total-duration current-performance) duration))
                (new-total-calories (+ (get total-calories-burned current-performance) calories-burned))
                (new-avg-intensity (/ (+ (* (get average-intensity current-performance) (get total-workouts current-performance)) intensity) new-total-workouts))
            )
            
            (map-set user-performance user
                (merge current-performance {
                    total-workouts: new-total-workouts,
                    total-duration: new-total-duration,
                    total-calories-burned: new-total-calories,
                    average-intensity: new-avg-intensity,
                    last-workout: workout-date
                })
            )
            
            ;; Record detailed workout intensity
            (map-set workout-intensity { user: user, workout-date: workout-date }
                {
                    perceived-exertion: perceived-exertion,
                    heart-rate-avg: heart-rate-avg,
                    heart-rate-max: (+ heart-rate-avg u20), ;; Estimate
                    calories-per-minute: (/ calories-burned duration),
                    difficulty-completed: intensity,
                    recovery-time: u24, ;; 24 hours default
                    energy-after: energy-after,
                    soreness-level: u3 ;; Default moderate
                }
            )
        )
        
        (ok "Workout performance recorded")
    )
)

;; Generate comprehensive performance analysis
(define-public (generate-performance-analysis (user principal))
    (let
        (
            (user-performance-data (unwrap! (map-get? user-performance user) ERR_USER_NOT_FOUND))
            (analysis-id (+ (var-get analysis-counter) u1))
            (performance-score (calculate-performance-score user))
        )
        
        (var-set analysis-counter analysis-id)
        
        (let
            (
                (recommendations (generate-recommendations performance-score (get performance-trend user-performance-data)))
                (trend (get performance-trend user-performance-data))
            )
            
            (map-set performance-analyses { user: user, analysis-id: analysis-id }
                {
                    analysis-date: stacks-block-height,
                    overall-score: performance-score,
                    strengths: (list "Consistency" "Dedication" "Progress tracking" "Goal setting" "Motivation"),
                    areas-for-improvement: (list "Intensity" "Duration" "Variety" "Recovery" "Nutrition"),
                    recommendations: recommendations,
                    predicted-improvements: (list 
                        "Strength +15% in 8 weeks"
                        "Endurance +25% in 12 weeks"
                        "Weight loss 5-8 lbs in 10 weeks"
                        "Flexibility +20% in 6 weeks"
                        "Overall fitness +30% in 16 weeks"
                    ),
                    next-milestone: "Complete 50 workouts",
                    confidence-level: (if (> performance-score u70) u85 u65),
                    analysis-summary: "Your fitness journey shows positive momentum. Continue current routine with minor adjustments."
                }
            )
        )
        
        (ok analysis-id)
    )
)

;; Set performance goal
(define-public (set-performance-goal 
    (user principal)
    (goal-id uint)
    (goal-type uint)
    (target-value uint)
    (target-date uint)
)
    (let
        ((current-performance (unwrap! (map-get? user-performance user) ERR_USER_NOT_FOUND)))
        
        (asserts! (and (>= goal-type u1) (<= goal-type u4)) ERR_INVALID_DATA)
        (asserts! (> target-date stacks-block-height) ERR_INVALID_DATA)
        
        (map-set performance-goals { user: user, goal-id: goal-id }
            {
                goal-type: goal-type,
                target-value: target-value,
                current-value: u0,
                start-date: stacks-block-height,
                target-date: target-date,
                progress-percentage: u0,
                is-achieved: false,
                is-active: true
            }
        )
        
        (ok "Performance goal set successfully")
    )
)

;; Award achievement
(define-public (award-achievement 
    (user principal)
    (achievement-id uint)
    (achievement-type uint)
    (title (string-ascii 100))
    (description (string-ascii 200))
    (milestone-value uint)
    (category (string-ascii 30))
)
    (begin
        (asserts! (is-some (map-get? user-performance user)) ERR_USER_NOT_FOUND)
        
        (map-set user-achievements { user: user, achievement-id: achievement-id }
            {
                achievement-type: achievement-type,
                title: title,
                description: description,
                earned-at: stacks-block-height,
                milestone-value: milestone-value,
                category: category,
                is-featured: true
            }
        )
        
        (ok "Achievement awarded successfully")
    )
)

;; Update performance trends
(define-public (update-performance-trends (user principal) (weekly-data (list 12 uint)))
    (let
        ((user-performance-data (unwrap! (map-get? user-performance user) ERR_USER_NOT_FOUND)))
        
        (map-set performance-trends user
            {
                weekly-averages: weekly-data,
                monthly-totals: (list u20 u18 u22 u25 u23 u27),
                improvement-rate: u15, ;; 15% improvement rate
                plateau-periods: u1,
                peak-performance-date: stacks-block-height,
                seasonal-patterns: (list u80 u75 u85 u90),
                preferred-workout-days: (list true false true true false true false),
                optimal-workout-time: u18, ;; 6 PM
                trend-direction: (analyze-performance-trend (list u60 u65 u70 u75))
            }
        )
        
        (ok "Performance trends updated")
    )
)

;; Read-only functions

(define-read-only (get-user-performance (user principal))
    (map-get? user-performance user)
)

(define-read-only (get-performance-analysis (user principal) (analysis-id uint))
    (map-get? performance-analyses { user: user, analysis-id: analysis-id })
)

(define-read-only (get-user-achievement (user principal) (achievement-id uint))
    (map-get? user-achievements { user: user, achievement-id: achievement-id })
)

(define-read-only (get-performance-goal (user principal) (goal-id uint))
    (map-get? performance-goals { user: user, goal-id: goal-id })
)

(define-read-only (get-workout-intensity (user principal) (workout-date uint))
    (map-get? workout-intensity { user: user, workout-date: workout-date })
)

(define-read-only (get-performance-trends (user principal))
    (map-get? performance-trends user)
)

(define-read-only (get-peer-comparison (user principal))
    (map-get? peer-comparisons user)
)

(define-read-only (get-analysis-count)
    (var-get analysis-counter)
)

(define-read-only (get-total-tracked-users)
    (var-get total-tracked-users)
)

(define-read-only (is-contract-active)
    (var-get contract-active)
)

