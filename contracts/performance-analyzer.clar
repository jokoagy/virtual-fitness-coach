;; Performance Analyzer Smart Contract
;; Module to analyze progress and recommend adjustments

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-RECORD-NOT-FOUND (err u404))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-INSUFFICIENT-DATA (err u405))
(define-constant ERR-ANALYSIS-FAILED (err u406))

;; Data Variables
(define-data-var performance-record-counter uint u0)
(define-data-var analysis-id-counter uint u0)
(define-data-var goal-id-counter uint u0)
(define-data-var measurement-id-counter uint u0)

;; Performance records for individual exercises
(define-map performance-records
    { user: principal, record-id: uint }
    {
        exercise-id: uint,
        workout-date: uint,
        sets-completed: uint,
        reps-achieved: (list 10 uint),
        weights-used: (list 10 uint),
        rest-periods: (list 10 uint),
        perceived-exertion: uint,
        form-rating: uint,
        completion-time: uint,
        notes: (string-ascii 256)
    }
)

;; Body composition and fitness measurements
(define-map fitness-measurements
    { user: principal, measurement-id: uint }
    {
        measurement-date: uint,
        body-weight: uint,
        body-fat-percentage: uint,
        muscle-mass: uint,
        resting-heart-rate: uint,
        blood-pressure-systolic: uint,
        blood-pressure-diastolic: uint,
        vo2-max: uint,
        flexibility-score: uint,
        measurement-type: (string-ascii 32)
    }
)

;; Strength and endurance benchmarks
(define-map strength-benchmarks
    { user: principal, exercise-id: uint }
    {
        one-rep-max: uint,
        five-rep-max: uint,
        ten-rep-max: uint,
        last-updated: uint,
        progression-rate: int,
        personal-best: uint,
        plateau-duration: uint
    }
)

;; Workout performance analytics
(define-map workout-analytics
    { user: principal, analysis-id: uint }
    {
        analysis-date: uint,
        time-period-start: uint,
        time-period-end: uint,
        total-workouts: uint,
        avg-session-duration: uint,
        total-volume: uint,
        intensity-average: uint,
        consistency-score: uint,
        improvement-rate: int,
        analysis-type: (string-ascii 32)
    }
)

;; User fitness goals and progress
(define-map fitness-goals
    { user: principal, goal-id: uint }
    {
        goal-description: (string-ascii 256),
        goal-type: (string-ascii 32),
        target-value: uint,
        current-value: uint,
        start-date: uint,
        target-date: uint,
        priority: uint,
        status: (string-ascii 16),
        milestones: (list 5 uint)
    }
)

;; Performance insights and recommendations
(define-map performance-insights
    { user: principal, analysis-id: uint }
    {
        insight-type: (string-ascii 32),
        confidence-score: uint,
        recommendation: (string-ascii 512),
        supporting-data: (string-ascii 256),
        priority: uint,
        implementation-difficulty: uint,
        expected-impact: uint,
        generated-at: uint
    }
)

;; Recovery and fatigue tracking
(define-map recovery-metrics
    { user: principal, date: uint }
    {
        sleep-hours: uint,
        sleep-quality: uint,
        stress-level: uint,
        muscle-soreness: uint,
        energy-level: uint,
        hydration-level: uint,
        nutrition-quality: uint,
        recovery-score: uint
    }
)

;; Exercise-specific performance trends
(define-map exercise-trends
    { user: principal, exercise-id: uint }
    {
        trend-direction: (string-ascii 16),
        trend-strength: uint,
        peak-performance: uint,
        recent-average: uint,
        variance: uint,
        last-analysis: uint,
        prediction-confidence: uint
    }
)

;; Performance comparison data
(define-map performance-comparisons
    { user: principal }
    {
        age-group-percentile: uint,
        gender-group-percentile: uint,
        experience-group-percentile: uint,
        improvement-rate-percentile: uint,
        consistency-percentile: uint,
        last-comparison: uint
    }
)

;; Private helper functions
(define-private (increment-record-counter)
    (let ((current-id (var-get performance-record-counter)))
        (var-set performance-record-counter (+ current-id u1))
        current-id
    )
)

(define-private (increment-analysis-counter)
    (let ((current-id (var-get analysis-id-counter)))
        (var-set analysis-id-counter (+ current-id u1))
        current-id
    )
)

(define-private (increment-goal-counter)
    (let ((current-id (var-get goal-id-counter)))
        (var-set goal-id-counter (+ current-id u1))
        current-id
    )
)

(define-private (increment-measurement-counter)
    (let ((current-id (var-get measurement-id-counter)))
        (var-set measurement-id-counter (+ current-id u1))
        current-id
    )
)

(define-private (calculate-volume (reps (list 10 uint)) (weights (list 10 uint)))
    ;; Simplified volume calculation (sum of reps * weights)
    (fold + (map * reps weights) u0)
)

(define-private (calculate-intensity-score (weights (list 10 uint)) (max-weight uint))
    ;; Calculate relative intensity as percentage of max
    (if (> max-weight u0)
        (/ (* (fold + weights u0) u100) (* (len weights) max-weight))
        u0
    )
)

(define-private (is-valid-exertion (rating uint))
    (and (>= rating u1) (<= rating u10))
)

(define-private (calculate-progression-rate (old-value uint) (new-value uint) (time-period uint))
    (if (and (> time-period u0) (> old-value u0))
        (/ (* (- new-value old-value) u100) (* old-value time-period))
        0
    )
)

;; Public Functions

;; Record workout performance
(define-public (record-performance
    (exercise-id uint)
    (workout-date uint)
    (sets-completed uint)
    (reps-achieved (list 10 uint))
    (weights-used (list 10 uint))
    (rest-periods (list 10 uint))
    (perceived-exertion uint)
    (form-rating uint)
    (completion-time uint)
    (notes (string-ascii 256))
)
    (let ((record-id (increment-record-counter)))
        (if (and (is-valid-exertion perceived-exertion) (is-valid-exertion form-rating))
            (begin
                (map-set performance-records
                    { user: tx-sender, record-id: record-id }
                    {
                        exercise-id: exercise-id,
                        workout-date: workout-date,
                        sets-completed: sets-completed,
                        reps-achieved: reps-achieved,
                        weights-used: weights-used,
                        rest-periods: rest-periods,
                        perceived-exertion: perceived-exertion,
                        form-rating: form-rating,
                        completion-time: completion-time,
                        notes: notes
                    }
                )
                (ok record-id)
            )
            ERR-INVALID-INPUT
        )
    )
)

;; Record fitness measurements
(define-public (record-fitness-measurement
    (body-weight uint)
    (body-fat-percentage uint)
    (muscle-mass uint)
    (resting-heart-rate uint)
    (blood-pressure-systolic uint)
    (blood-pressure-diastolic uint)
    (vo2-max uint)
    (flexibility-score uint)
    (measurement-type (string-ascii 32))
)
    (let ((measurement-id (increment-measurement-counter)))
        (begin
            (map-set fitness-measurements
                { user: tx-sender, measurement-id: measurement-id }
                {
                    measurement-date: stacks-block-height,
                    body-weight: body-weight,
                    body-fat-percentage: body-fat-percentage,
                    muscle-mass: muscle-mass,
                    resting-heart-rate: resting-heart-rate,
                    blood-pressure-systolic: blood-pressure-systolic,
                    blood-pressure-diastolic: blood-pressure-diastolic,
                    vo2-max: vo2-max,
                    flexibility-score: flexibility-score,
                    measurement-type: measurement-type
                }
            )
            (ok measurement-id)
        )
    )
)

;; Update strength benchmarks
(define-public (update-strength-benchmark
    (exercise-id uint)
    (one-rep-max uint)
    (five-rep-max uint)
    (ten-rep-max uint)
    (personal-best uint)
)
    (let ((current-benchmark (map-get? strength-benchmarks { user: tx-sender, exercise-id: exercise-id })))
        (match current-benchmark
            existing-benchmark
                (let ((progression (calculate-progression-rate 
                                      (get one-rep-max existing-benchmark) 
                                      one-rep-max 
                                      (- stacks-block-height (get last-updated existing-benchmark)))))
                    (map-set strength-benchmarks
                        { user: tx-sender, exercise-id: exercise-id }
                        {
                            one-rep-max: one-rep-max,
                            five-rep-max: five-rep-max,
                            ten-rep-max: ten-rep-max,
                            last-updated: stacks-block-height,
                            progression-rate: progression,
                            personal-best: (if (> personal-best (get personal-best existing-benchmark)) personal-best (get personal-best existing-benchmark)),
                            plateau-duration: (if (is-eq one-rep-max (get one-rep-max existing-benchmark)) 
                                                (+ (get plateau-duration existing-benchmark) u1) 
                                                u0)
                        }
                    )
                    (ok true)
                )
            ;; First time recording this exercise
            (begin
                (map-set strength-benchmarks
                    { user: tx-sender, exercise-id: exercise-id }
                    {
                        one-rep-max: one-rep-max,
                        five-rep-max: five-rep-max,
                        ten-rep-max: ten-rep-max,
                        last-updated: stacks-block-height,
                        progression-rate: 0,
                        personal-best: personal-best,
                        plateau-duration: u0
                    }
                )
                (ok true)
            )
        )
    )
)

;; Create fitness goal
(define-public (create-fitness-goal
    (goal-description (string-ascii 256))
    (goal-type (string-ascii 32))
    (target-value uint)
    (current-value uint)
    (target-date uint)
    (priority uint)
    (milestones (list 5 uint))
)
    (let ((goal-id (increment-goal-counter)))
        (begin
            (map-set fitness-goals
                { user: tx-sender, goal-id: goal-id }
                {
                    goal-description: goal-description,
                    goal-type: goal-type,
                    target-value: target-value,
                    current-value: current-value,
                    start-date: stacks-block-height,
                    target-date: target-date,
                    priority: priority,
                    status: "active",
                    milestones: milestones
                }
            )
            (ok goal-id)
        )
    )
)

;; Update goal progress
(define-public (update-goal-progress (goal-id uint) (current-value uint))
    (match (map-get? fitness-goals { user: tx-sender, goal-id: goal-id })
        goal (let ((progress-percentage (/ (* current-value u100) (get target-value goal))))
                (map-set fitness-goals
                    { user: tx-sender, goal-id: goal-id }
                    (merge goal {
                        current-value: current-value,
                        status: (if (>= current-value (get target-value goal)) "completed" "active")
                    })
                )
                (ok progress-percentage)
            )
        ERR-RECORD-NOT-FOUND
    )
)

;; Generate workout analytics
(define-public (generate-workout-analytics
    (time-period-start uint)
    (time-period-end uint)
    (analysis-type (string-ascii 32))
)
    (let ((analysis-id (increment-analysis-counter)))
        (begin
            ;; This would typically involve complex calculations
            ;; For now, we'll store placeholder values that would be calculated
            (map-set workout-analytics
                { user: tx-sender, analysis-id: analysis-id }
                {
                    analysis-date: stacks-block-height,
                    time-period-start: time-period-start,
                    time-period-end: time-period-end,
                    total-workouts: u0, ;; Would be calculated from performance records
                    avg-session-duration: u0, ;; Would be calculated
                    total-volume: u0, ;; Would be calculated
                    intensity-average: u0, ;; Would be calculated
                    consistency-score: u0, ;; Would be calculated
                    improvement-rate: 0, ;; Would be calculated
                    analysis-type: analysis-type
                }
            )
            (ok analysis-id)
        )
    )
)

;; Record recovery metrics
(define-public (record-recovery-metrics
    (date uint)
    (sleep-hours uint)
    (sleep-quality uint)
    (stress-level uint)
    (muscle-soreness uint)
    (energy-level uint)
    (hydration-level uint)
    (nutrition-quality uint)
)
    (let ((recovery-score (/ (+ sleep-quality energy-level hydration-level nutrition-quality
                               (- u10 stress-level) (- u10 muscle-soreness)) u6)))
        (begin
            (map-set recovery-metrics
                { user: tx-sender, date: date }
                {
                    sleep-hours: sleep-hours,
                    sleep-quality: sleep-quality,
                    stress-level: stress-level,
                    muscle-soreness: muscle-soreness,
                    energy-level: energy-level,
                    hydration-level: hydration-level,
                    nutrition-quality: nutrition-quality,
                    recovery-score: recovery-score
                }
            )
            (ok recovery-score)
        )
    )
)

;; Generate performance insights
(define-public (generate-performance-insight
    (insight-type (string-ascii 32))
    (confidence-score uint)
    (recommendation (string-ascii 512))
    (supporting-data (string-ascii 256))
    (priority uint)
    (implementation-difficulty uint)
    (expected-impact uint)
)
    (let ((analysis-id (increment-analysis-counter)))
        (begin
            (map-set performance-insights
                { user: tx-sender, analysis-id: analysis-id }
                {
                    insight-type: insight-type,
                    confidence-score: confidence-score,
                    recommendation: recommendation,
                    supporting-data: supporting-data,
                    priority: priority,
                    implementation-difficulty: implementation-difficulty,
                    expected-impact: expected-impact,
                    generated-at: stacks-block-height
                }
            )
            (ok analysis-id)
        )
    )
)

;; Update exercise performance trend
(define-public (update-exercise-trend
    (exercise-id uint)
    (trend-direction (string-ascii 16))
    (trend-strength uint)
    (peak-performance uint)
    (recent-average uint)
    (variance uint)
    (prediction-confidence uint)
)
    (begin
        (map-set exercise-trends
            { user: tx-sender, exercise-id: exercise-id }
            {
                trend-direction: trend-direction,
                trend-strength: trend-strength,
                peak-performance: peak-performance,
                recent-average: recent-average,
                variance: variance,
                last-analysis: stacks-block-height,
                prediction-confidence: prediction-confidence
            }
        )
        (ok true)
    )
)

;; Read-only functions

;; Get performance record
(define-read-only (get-performance-record (user principal) (record-id uint))
    (map-get? performance-records { user: user, record-id: record-id })
)

;; Get fitness measurement
(define-read-only (get-fitness-measurement (user principal) (measurement-id uint))
    (map-get? fitness-measurements { user: user, measurement-id: measurement-id })
)

;; Get strength benchmark
(define-read-only (get-strength-benchmark (user principal) (exercise-id uint))
    (map-get? strength-benchmarks { user: user, exercise-id: exercise-id })
)

;; Get workout analytics
(define-read-only (get-workout-analytics (user principal) (analysis-id uint))
    (map-get? workout-analytics { user: user, analysis-id: analysis-id })
)

;; Get fitness goal
(define-read-only (get-fitness-goal (user principal) (goal-id uint))
    (map-get? fitness-goals { user: user, goal-id: goal-id })
)

;; Get performance insight
(define-read-only (get-performance-insight (user principal) (analysis-id uint))
    (map-get? performance-insights { user: user, analysis-id: analysis-id })
)

;; Get recovery metrics
(define-read-only (get-recovery-metrics (user principal) (date uint))
    (map-get? recovery-metrics { user: user, date: date })
)

;; Get exercise trend
(define-read-only (get-exercise-trend (user principal) (exercise-id uint))
    (map-get? exercise-trends { user: user, exercise-id: exercise-id })
)

;; Get performance comparison
(define-read-only (get-performance-comparison (user principal))
    (map-get? performance-comparisons { user: user })
)

;; Get current counters
(define-read-only (get-record-counter)
    (var-get performance-record-counter)
)

(define-read-only (get-analysis-counter)
    (var-get analysis-id-counter)
)

(define-read-only (get-goal-counter)
    (var-get goal-id-counter)
)

(define-read-only (get-measurement-counter)
    (var-get measurement-id-counter)
)

