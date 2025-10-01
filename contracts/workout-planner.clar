;; Workout Planner Smart Contract
;; Module to design personalized workout programs

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_WORKOUT_NOT_FOUND (err u402))
(define-constant ERR_INVALID_DATA (err u403))
(define-constant ERR_USER_NOT_FOUND (err u404))
(define-constant ERR_INVALID_FITNESS_LEVEL (err u405))

;; Fitness levels: 1=Beginner, 2=Intermediate, 3=Advanced, 4=Expert
(define-constant MIN_FITNESS_LEVEL u1)
(define-constant MAX_FITNESS_LEVEL u4)
(define-constant MIN_DURATION u10) ;; 10 minutes
(define-constant MAX_DURATION u180) ;; 3 hours

;; Data Variables
(define-data-var workout-counter uint u0)
(define-data-var exercise-counter uint u0)
(define-data-var total-users uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; User fitness profiles
(define-map user-profiles
    principal
    {
        fitness-level: uint,
        age: uint,
        weight: uint,
        height: uint,
        fitness-goals: (list 5 (string-ascii 30)),
        available-equipment: (list 10 (string-ascii 30)),
        workout-frequency: uint,
        preferred-duration: uint,
        injury-notes: (string-ascii 200),
        experience-level: uint,
        last-updated: uint,
        is-active: bool
    }
)

;; Exercise database
(define-map exercises
    uint
    {
        name: (string-ascii 100),
        category: (string-ascii 30), ;; strength, cardio, flexibility, etc
        muscle-groups: (list 5 (string-ascii 30)),
        equipment-needed: (list 3 (string-ascii 30)),
        difficulty: uint,
        duration: uint,
        calories-per-minute: uint,
        instructions: (string-ascii 500),
        safety-notes: (string-ascii 200),
        is-active: bool
    }
)

;; Workout plans
(define-map workout-plans
    uint
    {
        plan-id: uint,
        user: principal,
        name: (string-ascii 100),
        description: (string-ascii 300),
        exercises: (list 15 uint),
        sets: (list 15 uint),
        reps: (list 15 uint),
        rest-periods: (list 15 uint),
        total-duration: uint,
        difficulty-level: uint,
        target-calories: uint,
        created-at: uint,
        is-active: bool
    }
)

;; Workout sessions (tracking actual workouts)
(define-map workout-sessions
    { user: principal, session-id: uint }
    {
        workout-plan-id: uint,
        start-time: uint,
        end-time: uint,
        completed-exercises: (list 15 uint),
        actual-sets: (list 15 uint),
        actual-reps: (list 15 uint),
        calories-burned: uint,
        difficulty-rating: uint,
        energy-level-before: uint,
        energy-level-after: uint,
        notes: (string-ascii 200),
        is-completed: bool
    }
)

;; User workout schedules
(define-map workout-schedules
    principal
    {
        weekly-plan: (list 7 uint), ;; workout-plan-ids for each day
        rest-days: (list 7 bool),
        preferred-times: (list 7 uint), ;; preferred time for each day
        current-week: uint,
        total-weekly-duration: uint,
        goals-for-week: (list 3 (string-ascii 50)),
        is-active: bool
    }
)

;; Workout recommendations
(define-map workout-recommendations
    principal
    {
        recommended-plans: (list 5 uint),
        recommendation-reasons: (list 5 (string-ascii 100)),
        priority-scores: (list 5 uint),
        estimated-improvements: (list 5 (string-ascii 50)),
        generated-at: uint,
        is-valid: bool
    }
)

;; Private Functions

;; Calculate user's fitness score based on profile
(define-private (calculate-fitness-score (user principal))
    (match (map-get? user-profiles user)
        profile
        (let
            (
                (level (get fitness-level profile))
                (frequency (get workout-frequency profile))
                (experience (get experience-level profile))
            )
            (+ (* level u20) (* frequency u10) (* experience u15))
        )
        u0
    )
)

;; Determine appropriate workout difficulty
(define-private (calculate-workout-difficulty (fitness-score uint))
    (if (<= fitness-score u30)
        u1 ;; Beginner
        (if (<= fitness-score u60)
            u2 ;; Intermediate
            (if (<= fitness-score u85)
                u3 ;; Advanced
                u4 ;; Expert
            )
        )
    )
)

;; Generate exercise recommendations based on goals
(define-private (recommend-exercises (goals (list 5 (string-ascii 30))) (fitness-level uint))
    (if (< fitness-level u3)
        (list u1 u2 u3 u4 u5) ;; Basic exercises
        (list u6 u7 u8 u9 u10) ;; Advanced exercises
    )
)

;; Public Functions

;; Create user fitness profile
(define-public (create-user-profile 
    (fitness-level uint)
    (age uint)
    (weight uint)
    (height uint)
    (goals (list 5 (string-ascii 30)))
    (equipment (list 10 (string-ascii 30)))
    (frequency uint)
    (duration uint)
    (injuries (string-ascii 200))
    (experience uint)
)
    (begin
        (asserts! (and (>= fitness-level MIN_FITNESS_LEVEL) (<= fitness-level MAX_FITNESS_LEVEL)) ERR_INVALID_FITNESS_LEVEL)
        (asserts! (and (>= duration MIN_DURATION) (<= duration MAX_DURATION)) ERR_INVALID_DATA)
        (asserts! (var-get contract-active) ERR_NOT_AUTHORIZED)
        
        ;; Update user count if new user
        (if (is-none (map-get? user-profiles tx-sender))
            (var-set total-users (+ (var-get total-users) u1))
            true
        )
        
        (map-set user-profiles tx-sender
            {
                fitness-level: fitness-level,
                age: age,
                weight: weight,
                height: height,
                fitness-goals: goals,
                available-equipment: equipment,
                workout-frequency: frequency,
                preferred-duration: duration,
                injury-notes: injuries,
                experience-level: experience,
                last-updated: stacks-block-height,
                is-active: true
            }
        )
        
        (ok "User profile created successfully")
    )
)

;; Create exercise entry
(define-public (create-exercise
    (name (string-ascii 100))
    (category (string-ascii 30))
    (muscle-groups (list 5 (string-ascii 30)))
    (equipment (list 3 (string-ascii 30)))
    (difficulty uint)
    (duration uint)
    (calories-per-min uint)
    (instructions (string-ascii 500))
    (safety-notes (string-ascii 200))
)
    (let
        ((exercise-id (+ (var-get exercise-counter) u1)))
        (asserts! (and (>= difficulty u1) (<= difficulty u5)) ERR_INVALID_DATA)
        (asserts! (> duration u0) ERR_INVALID_DATA)
        
        (var-set exercise-counter exercise-id)
        
        (map-set exercises exercise-id
            {
                name: name,
                category: category,
                muscle-groups: muscle-groups,
                equipment-needed: equipment,
                difficulty: difficulty,
                duration: duration,
                calories-per-minute: calories-per-min,
                instructions: instructions,
                safety-notes: safety-notes,
                is-active: true
            }
        )
        
        (ok exercise-id)
    )
)

;; Generate personalized workout plan
(define-public (generate-workout-plan (user principal) (plan-name (string-ascii 100)) (target-duration uint))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles user) ERR_USER_NOT_FOUND))
            (plan-id (+ (var-get workout-counter) u1))
            (fitness-score (calculate-fitness-score user))
            (recommended-exercises (recommend-exercises (get fitness-goals user-profile) (get fitness-level user-profile)))
        )
        
        (var-set workout-counter plan-id)
        
        (map-set workout-plans plan-id
            {
                plan-id: plan-id,
                user: user,
                name: plan-name,
                description: "Personalized workout plan based on your fitness profile",
                exercises: recommended-exercises,
                sets: (list u3 u3 u3 u2 u2),
                reps: (list u12 u10 u15 u8 u10),
                rest-periods: (list u60 u45 u30 u90 u60),
                total-duration: target-duration,
                difficulty-level: (calculate-workout-difficulty fitness-score),
                target-calories: (* target-duration u8), ;; Estimate 8 calories per minute
                created-at: stacks-block-height,
                is-active: true
            }
        )
        
        (ok plan-id)
    )
)

;; Start workout session
(define-public (start-workout-session (user principal) (session-id uint) (plan-id uint))
    (let
        (
            (workout-plan (unwrap! (map-get? workout-plans plan-id) ERR_WORKOUT_NOT_FOUND))
            (user-profile (unwrap! (map-get? user-profiles user) ERR_USER_NOT_FOUND))
        )
        (asserts! (get is-active workout-plan) ERR_WORKOUT_NOT_FOUND)
        (asserts! (get is-active user-profile) ERR_NOT_AUTHORIZED)
        
        (map-set workout-sessions { user: user, session-id: session-id }
            {
                workout-plan-id: plan-id,
                start-time: stacks-block-height,
                end-time: u0,
                completed-exercises: (list),
                actual-sets: (list),
                actual-reps: (list),
                calories-burned: u0,
                difficulty-rating: u0,
                energy-level-before: u5, ;; Default neutral
                energy-level-after: u0,
                notes: "",
                is-completed: false
            }
        )
        
        (ok "Workout session started successfully")
    )
)

;; Complete workout session
(define-public (complete-workout-session 
    (user principal) 
    (session-id uint) 
    (completed-exercises (list 15 uint))
    (actual-sets (list 15 uint))
    (actual-reps (list 15 uint))
    (calories-burned uint)
    (difficulty-rating uint)
    (energy-after uint)
    (notes (string-ascii 200))
)
    (let
        (
            (session (unwrap! (map-get? workout-sessions { user: user, session-id: session-id }) ERR_WORKOUT_NOT_FOUND))
        )
        (asserts! (not (get is-completed session)) ERR_INVALID_DATA)
        (asserts! (and (>= difficulty-rating u1) (<= difficulty-rating u10)) ERR_INVALID_DATA)
        
        (map-set workout-sessions { user: user, session-id: session-id }
            (merge session {
                end-time: stacks-block-height,
                completed-exercises: completed-exercises,
                actual-sets: actual-sets,
                actual-reps: actual-reps,
                calories-burned: calories-burned,
                difficulty-rating: difficulty-rating,
                energy-level-after: energy-after,
                notes: notes,
                is-completed: true
            })
        )
        
        (ok "Workout session completed successfully")
    )
)

;; Create workout schedule
(define-public (create-workout-schedule 
    (user principal)
    (weekly-plan (list 7 uint))
    (rest-days (list 7 bool))
    (preferred-times (list 7 uint))
    (goals (list 3 (string-ascii 50)))
)
    (let
        ((user-profile (unwrap! (map-get? user-profiles user) ERR_USER_NOT_FOUND)))
        
        (map-set workout-schedules user
            {
                weekly-plan: weekly-plan,
                rest-days: rest-days,
                preferred-times: preferred-times,
                current-week: (/ stacks-block-height u1008), ;; Approximate weeks
                total-weekly-duration: u300, ;; Default 5 hours per week
                goals-for-week: goals,
                is-active: true
            }
        )
        
        (ok "Workout schedule created successfully")
    )
)

;; Generate workout recommendations
(define-public (generate-recommendations (user principal))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles user) ERR_USER_NOT_FOUND))
            (fitness-score (calculate-fitness-score user))
        )
        (map-set workout-recommendations user
            {
                recommended-plans: (list u1 u2 u3 u4 u5),
                recommendation-reasons: (list 
                    "Based on fitness level"
                    "Matches your goals"
                    "Uses available equipment"
                    "Appropriate duration"
                    "Progressive difficulty"
                ),
                priority-scores: (list u90 u85 u80 u75 u70),
                estimated-improvements: (list 
                    "Strength +15%"
                    "Endurance +20%"
                    "Flexibility +10%"
                    "Balance +12%"
                    "Coordination +8%"
                ),
                generated-at: stacks-block-height,
                is-valid: true
            }
        )
        
        (ok "Recommendations generated successfully")
    )
)

;; Read-only functions

(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

(define-read-only (get-exercise (exercise-id uint))
    (map-get? exercises exercise-id)
)

(define-read-only (get-workout-plan (plan-id uint))
    (map-get? workout-plans plan-id)
)

(define-read-only (get-workout-session (user principal) (session-id uint))
    (map-get? workout-sessions { user: user, session-id: session-id })
)

(define-read-only (get-workout-schedule (user principal))
    (map-get? workout-schedules user)
)

(define-read-only (get-recommendations (user principal))
    (map-get? workout-recommendations user)
)

(define-read-only (get-workout-count)
    (var-get workout-counter)
)

(define-read-only (get-exercise-count)
    (var-get exercise-counter)
)

(define-read-only (get-total-users)
    (var-get total-users)
)

(define-read-only (is-contract-active)
    (var-get contract-active)
)

