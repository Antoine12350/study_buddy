# StudyBuddy Project Design Blueprint

## 1) Product Direction

StudyBuddy is a student productivity and collaboration app with five core pillars:
- Planner: tasks, assignments, and deadlines
- Focus: Pomodoro sessions and study-time tracking
- Notes: subject-based notes and file attachments
- Collaboration: group study rooms with chat and shared sessions
- Dashboard: personal, data-driven study overview

Success criteria for first release:
- A student can sign up, log in, and create profile basics
- A student can create and complete tasks
- A student can run timed study sessions and see session history
- A student can create notes, organize by folder/subject, and search
- A student can create/join a room and chat in real time
- Dashboard reflects real data from all modules

## 2) Current State (From Existing App)

Already present in UI structure:
- Login and register pages
- Dashboard shell
- Notes folders and note pages
- Room exploration and room details
- Quiz page and search page
- In-memory authentication service

Current gap:
- Mostly static/demo data
- No persistent backend
- No state architecture for scale
- No production-ready authentication and sync

## 3) Scope Definition

### MVP (must-have)
- Email/password auth (persistent)
- Profile setup (name, school, subjects)
- Planner CRUD with due dates and completion
- Pomodoro timer with saved sessions
- Notes CRUD with subject/folder organization
- Room create/join by room code
- Room chat (real time text)
- Dashboard widgets:
  - Today tasks
  - Upcoming deadlines
  - Study hours this week
  - Active room count

### V1.1 (should-have)
- Google sign-in
- Push reminders for deadlines/sessions
- File attachment to notes
- Presence status in rooms (online/away)

### V2 (nice-to-have)
- AI study assistant
- Auto quiz generation from notes
- Video rooms
- Offline-first sync

## 4) Recommended Technical Architecture

## Frontend
- Flutter (existing)
- Architecture: Feature-first + Clean layers
- State management: Riverpod (recommended) or BLoC
- Navigation: go_router
- Local cache: Hive or Isar

Suggested folder structure:

lib/
  app/
    router/
    theme/
    di/
  core/
    error/
    utils/
    widgets/
    constants/
  features/
    auth/
      data/
      domain/
      presentation/
    planner/
      data/
      domain/
      presentation/
    timer/
      data/
      domain/
      presentation/
    notes/
      data/
      domain/
      presentation/
    rooms/
      data/
      domain/
      presentation/
    dashboard/
      data/
      domain/
      presentation/

## Backend
For fastest delivery, prefer Firebase stack:
- Auth: Firebase Auth (email/password + Google)
- Database: Cloud Firestore
- Realtime chat: Firestore listeners (or RTDB)
- Storage: Firebase Storage
- Notifications: Firebase Cloud Messaging
- Analytics/crash: Firebase Analytics + Crashlytics

Alternative for SQL-first team: Supabase.

## 5) Data Model Design (Core Entities)

### User
- id
- email
- fullName
- school
- subjects[]
- photoUrl
- createdAt
- lastActiveAt

### TaskItem
- id
- userId
- title
- subject
- dueAt
- priority (low/medium/high)
- status (todo/done)
- createdAt
- updatedAt

### StudySession
- id
- userId
- subject
- durationMinutes
- startedAt
- endedAt
- completed (bool)

### NoteFolder
- id
- userId
- name
- color
- createdAt

### Note
- id
- userId
- folderId
- title
- body
- tags[]
- attachmentUrls[]
- updatedAt

### StudyRoom
- id
- ownerId
- name
- roomCode
- subject
- memberIds[]
- isActive
- createdAt

### RoomMessage
- id
- roomId
- senderId
- text
- type (text/system/file)
- createdAt

## 6) Feature-Level Design

### Auth
User stories:
- As a student, I can register and log in securely.
- As a student, I can recover access if I forget password.

Acceptance criteria:
- Invalid input shows inline validation
- Login errors are actionable
- Session persists between app launches

### Planner
User stories:
- As a student, I can add tasks and due dates.
- As a student, I can view tasks by day/week and mark done.

Acceptance criteria:
- CRUD actions sync and persist
- Tasks update dashboard immediately

### Timer
User stories:
- As a student, I can run Pomodoro sessions.
- As a student, I can see weekly study-time summary.

Acceptance criteria:
- Timer survives temporary app backgrounding
- Completed sessions persist and appear on dashboard

### Notes
User stories:
- As a student, I can create subject folders and notes.
- As a student, I can search notes by title/content.

Acceptance criteria:
- Search response under 300ms on typical user dataset
- Notes and folders are editable/deletable with confirmation

### Rooms
User stories:
- As a student, I can create and join rooms using room code.
- As a student, I can chat in real time with members.

Acceptance criteria:
- Message delivery is near real time
- New members can load recent room history

### Dashboard
User stories:
- As a student, I can see my current learning status instantly.

Acceptance criteria:
- All cards are data-driven
- Empty states are meaningful and actionable

## 7) Navigation Map

- Splash / Session check
- Auth flow
  - Login
  - Register
  - Profile setup
- Main shell (tabbed)
  - Dashboard
  - Planner
  - Notes
  - Rooms
  - Profile
- Nested flows
  - Task detail/edit
  - Note detail/edit
  - Room detail/chat
  - Timer session view

## 8) Security and Rules

- Firestore rules must scope all user-owned documents by request.auth.uid
- Room membership must be validated before reading room messages
- Storage path should include userId and enforce owner access
- Never trust client-side role flags only

## 9) Quality Plan

Testing layers:
- Unit tests: domain logic, repositories, validators
- Widget tests: auth forms, planner list, timer interactions
- Integration tests: sign up -> create task -> start timer -> open dashboard

Definition of done for each feature:
- Feature implemented
- Tests added
- Error/loading/empty states handled
- Basic analytics event added

## 10) Delivery Roadmap (6 Iterations)

Iteration 1:
- Set architecture foundations (routing, state, DI, error handling)
- Integrate Firebase project
- Replace fake auth with Firebase Auth

Iteration 2:
- Profile setup + persistence
- Dashboard with real profile and placeholder metrics

Iteration 3:
- Planner full CRUD + dashboard deadlines widget

Iteration 4:
- Timer engine + session history + dashboard hours widget

Iteration 5:
- Notes folders + notes CRUD + search

Iteration 6:
- Rooms create/join + chat + online presence

## 11) Immediate Next Tasks For This Codebase

1. Add app-wide routing and feature module structure.
2. Replace in-memory auth service with Firebase Auth.
3. Introduce repository interfaces for auth, tasks, notes, rooms.
4. Build a minimal Planner page and connect it to Dashboard.
5. Add integration test for login and dashboard rendering.

## 12) Non-Functional Targets

- Cold start under 2.5s on mid-range Android device
- Crash-free sessions above 99.5%
- Core interactions (add task, save note, send message) under 500ms perceived latency
- Accessibility: minimum touch target and contrast compliance

---

This blueprint is designed to match your README vision and your current Flutter project state, while keeping implementation realistic in staged milestones.
