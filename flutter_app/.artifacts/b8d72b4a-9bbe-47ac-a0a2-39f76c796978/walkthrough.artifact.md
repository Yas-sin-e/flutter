# Walkthrough - Cours + Atelier (Mixte) Subject Type & Dropdown

Added a third subject evaluation type **"Cours + Atelier (MIXTE)"** alongside **Cours** and **Atelier**, with a dropdown selector in the "Manage Subjects" dialog and specialized calculation logic on the backend.

## Changes

### 1. Backend (`Matiere.java`, `NoteController.java`)
- Replaced `boolean isAtelier` with `String type` (`"COURS"`, `"ATELIER"`, `"MIXTE"`).
- Updated grade average calculation in `NoteController` to support all 3 types:
  - `ATELIER`: $\frac{\text{TP1} + \text{TP2}}{2}$
  - `COURS`: $\text{DS} \times 40\% + \text{Examen} \times 60\%$
  - `MIXTE`: $\left(\frac{\text{TP1} + \text{TP2}}{2}\right) \times 40\% + (\text{DS} \times 40\% + \text{Examen} \times 60\%) \times 60\%$

### 2. Frontend (`matiere.dart`, `subject_screen.dart`)
- Updated `Matiere` model with `type`.
- Added a Dropdown selector for **Subject Type** in `SubjectScreen` subject form dialog (**Cours**, **Atelier**, **Cours + Atelier (Mixte)**).

## Verification Results
- **`flutter analyze`**: **0 issues found**.
