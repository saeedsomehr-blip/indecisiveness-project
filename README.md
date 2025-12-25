# Indecisiveness-Project

MATLAB + Psychtoolbox experiment for adaptive preference learning and mixed self/algorithm trials.

## Requirements
- MATLAB
- Psychtoolbox (for all experimental tasks and UI)

## Quick start
1) Open MATLAB and set the working directory to this repo.
2) Run:

```matlab
main
```

The script runs:
- Frost Indecisiveness questionnaire
- Phase 1 adaptive preference learning
- Mixed phase with self and algorithm trials
- Saves `experiment_data_*.mat` to the repo root

## Analysis
- `analyze_subject.m` prompts for one `experiment_data_*.mat` file and exports Excel outputs.
- `analyze_group.m` aggregates all available `experiment_data_*.mat` files and exports group-level Excel outputs.

Both scripts write outputs to `analysis_outputs/` (created at runtime, ignored by `.gitignore`).

## Stimuli
- `pics/backpack` and `pics/notebook` must each contain exactly 7 images.
- `pics/clothes` contains practice images.

## Repository structure
- `phase1_learning/` Phase 1 adaptive learning logic.
- `phase_mixed/` Mixed-phase trial generation and execution.
- `preference_model/` Model update and selection utilities.
- `transitive_module/` Transitive graph updates and suppression.
- `utils/` Psychtoolbox helpers and shared utilities.
