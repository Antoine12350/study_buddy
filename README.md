# Study Buddy v2

Study Buddy v2 is a scholarly-focus productivity app for students who want deep work, structured planning, and collaborative learning spaces.

## Overview

StudyBuddy is a mobile application built to solve the everyday struggles students face: poor time management, studying alone, disorganized notes, and missed deadlines.

It brings together a study planner, Pomodoro timer, note manager, and real-time group study rooms into one simple, student-friendly platform. Every student gets a personalized dashboard powered by their own data, so no two experiences look the same.

## Features

### Study Planner

- Add assignments with subject, deadline, and priority level
- View tasks in daily or weekly calendar layout
- Get push notifications before deadlines
- Mark tasks complete and monitor progress

### Study Timer

- Pomodoro sessions: 25 min study, 5 min break
- Choose which subject you are studying
- Track total hours studied per subject
- Review your full session history

### Notes Manager

- Create, edit, and organize notes by subject
- Attach images and files to any note
- Cloud sync so notes are available across devices
- Search all notes instantly by keyword
- Share notes with classmates or inside study rooms

### Group Study Rooms

- Create a room and share a unique code with classmates
- Real-time group chat inside every room
- Share notes and files with the whole group
- Synced Pomodoro timer so everyone studies together
- See which members are online and active
- Host controls to manage members and sessions

### Personal Dashboard

- Fully personalized so each student sees only their own data
- Today's tasks, deadlines, and study streak at a glance
- Quick access to recent notes and active rooms
- Overview of study hours and academic progress

## Product Vision

Study Buddy treats learning as a curated ritual, not a checklist.

- Planner-driven academic execution
- Focus timer for uninterrupted deep work
- Scholarly notes and archival review
- Rooms for collaborative study
- Profile and growth analytics

## Design Direction

The shared UI set defines a strong "scholarly atrium" identity:

- Primary tone: deep botanical green
- Secondary tones: soft mint, parchment, and neutral gray
- Typography contrast:
	- Display serif for major headlines
	- Sans-serif for body text and controls
- Rounded cards, leaf motifs, and spacious vertical rhythm

## Core Navigation

Bottom navigation (persistent):

1. Home
2. Planner
3. Timer
4. Notes
5. Rooms

Top bars vary by context:

- Menu and profile on dashboard pages
- Back action on detail pages
- Search on content-heavy sections

## Screen Inventory (From Shared Mockups)

### Authentication and Entry

1. Splash
2. Onboarding / Landing
3. Login
4. Forgot Password
5. Sign Up

### Home and Engagement

6. Home Dashboard
7. Notifications
8. Profile / Preferences

### Planner Experience

9. Planner Day View
10. Create Task (New Mission)
11. Task Detail
12. Accomplishments Archive

### Focus Timer Journey

13. Timer Setup
14. Active Session
15. Session Complete

### Notes and Knowledge Vault

16. Academic Review
17. Scholarly Vault

## UX Patterns Captured

- Headline-first hierarchy for immediate context
- Card stacks with clear grouping by intent
- Status chips for subject, priority, and milestones
- Strong primary CTAs with high contrast
- Calm spacing to reduce cognitive noise

## Suggested Flutter Architecture

```text
lib/
	app/
		routes/
		theme/
	core/
		constants/
		utils/
		widgets/
	features/
		auth/
		home/
		planner/
		timer/
		notes/
		rooms/
		profile/
```

## Theme Tokens (Recommended)

```dart
class AppColors {
	static const deepGreen = Color(0xFF00513F);
	static const deepGreenDark = Color(0xFF003B2D);
	static const mint = Color(0xFFCFEAD9);
	static const softMint = Color(0xFFE7F2EA);
	static const parchment = Color(0xFFF5F6F3);
	static const textPrimary = Color(0xFF12241D);
	static const textSecondary = Color(0xFF4C5A54);
	static const danger = Color(0xFFB3261E);
}
```

## Accessibility and Quality

- Text and controls meet WCAG AA contrast
- Dynamic text scaling supported
- Touch targets at least 44x44 logical px
- Semantic labels for icon-only controls

## Delivery Phases

### Phase 1

1. Authentication flow
2. App shell, routing, and theme
3. Home dashboard and notifications

### Phase 2

1. Planner list, create task, and task detail
2. Timer setup, active, and completion flows
3. Notes review and vault listing

### Phase 3

1. Profile settings and privacy controls
2. Rooms collaboration refinements
3. Motion polish, accessibility, and performance

## Local Development

1. Install packages

```bash
flutter pub get
```

2. Run app

```bash
flutter run
```

3. Run tests

```bash
flutter test
```

## Implementation Progress

Completed in current build:

- Login and registration flow
- Dashboard shell and core navigation links
- Planner CRUD with dashboard integration
- Focus timer sessions with history
- Notes CRUD and search
- Room membership, chat, and realtime updates

In progress:

- Persistent backend hardening across all features
- Production-grade authentication and profile setup polish

## Immediate Next Step

1. Remove fake-auth fallback and enforce Firebase-only authentication flow
2. Add Google sign-in
3. Add push notifications for deadlines and sessions
