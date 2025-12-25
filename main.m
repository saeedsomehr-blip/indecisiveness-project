%% main.m – FULL EXPERIMENT PIPELINE
% ---------------------------------------------------------
% Runs the full experiment:
%
%   1) Questionnaire (Frost 1993)
%   2) Load images
%   3) Phase 1 (adaptive preference learning)
%   4) Generate mixed trials (Self + Algorithm)
%   5) Phase Mixed
%   6) Save all data
%
% ---------------------------------------------------------

clear; clc; close all;

participantID = input('Enter participant ID: ','s');
if isempty(participantID)
    participantID = 'anon';
end
participantID = strrep(participantID, ' ', '_');

%% ========== 0) ADD PATHS ==========
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'preference_model'));
addpath(fullfile(here,'phase1_learning'));
addpath(fullfile(here,'phase_mixed'));
addpath(fullfile(here,'questionnaires'));
addpath(fullfile(here,'utils'));
addpath(fullfile(here,'transitive_module'));
disp('Paths added successfully.');

%% ========== 1) RUN QUESTIONNAIRE ==========
disp('Running Frost Indecisiveness Questionnaire...');
frostScore = runQuestionnaire();
disp(['Indecisiveness score = ', num2str(frostScore)]);

%% ========== 2) LOAD IMAGES ==========
disp('Loading images...');
pics = loadImagesByCategory();   % expects pics.backpack.paths and pics.notebook.paths

% Check counts
nItems_back = length(pics.backpack.paths);
nItems_note = length(pics.notebook.paths);

if nItems_back ~= 7 || nItems_note ~= 7
    error('Each category must have exactly 7 images.');
end

nItems = nItems_back; % both are equal (7)

%% ========== 3) PHASE 1 (ADAPTIVE LEARNING) ==========
disp('=== Starting Phase 1: Adaptive Preference Learning ===');

% For phase 1, allow all possible pairs for now
pairs_backpack_phase1 = generatePairs(nItems);
pairs_notebook_phase1 = generatePairs(nItems);

allowedPairs.backpack = pairs_backpack_phase1;
allowedPairs.notebook = pairs_notebook_phase1;

nTrials_phase1 = 10;   % total mixed trials (split between two categories)

resultsPhase1 = runPhase1(pics, allowedPairs, nItems, nTrials_phase1);

modelFinal = resultsPhase1.modelFinal;   % contains model.backpack & model.notebook

disp('Phase 1 complete.');

% Phase 1 diagnostics export disabled.

%% ========== 4) CREATE PAIRS FOR PHASE MIXED ==========
disp('Generating mixed trials for Phase Mixed...');

% Create all possible pairs inside each category (for Mixed phase)
pairs_backpack = generatePairs(nItems);
pairs_notebook = generatePairs(nItems);

% Number per category
nSelf  = 2;   % e.g., 6 self trials per category
nAlgo  = 2;   % e.g., 6 algorithm trials per category

mixedTrials = generateMixedTrials(pairs_backpack, pairs_notebook, nSelf, nAlgo);

disp(['Total mixed trials = ', num2str(length(mixedTrials))]);

%% ========== 5) RUN PHASE MIXED ==========
disp('=== Starting Phase Mixed ===');

rtDelay = 0;
if exist('resultsPhase1','var') && isfield(resultsPhase1,'stats') && isfield(resultsPhase1.stats,'rtChoice') ...
        && isfield(resultsPhase1.stats.rtChoice,'mean') && ~isnan(resultsPhase1.stats.rtChoice.mean)
    rtDelay = resultsPhase1.stats.rtChoice.mean;
end

if exist('resultsPhase1','var') && isfield(resultsPhase1,'rtChoice') && ~isempty(resultsPhase1.rtChoice)
    rtDelay = median(resultsPhase1.rtChoice, 'omitnan');
end

resultsPhaseMixed = runPhaseMixed(mixedTrials, modelFinal, pics, rtDelay);

disp('Phase Mixed complete.');

%% ========== 6) SAVE DATA ==========
timestamp = datestr(now, 'yyyy_mm_dd_HH_MM_SS');
filename = ['experiment_data_' participantID '_' timestamp '.mat'];

save(filename, 'participantID', 'frostScore', 'resultsPhase1', 'resultsPhaseMixed', 'modelFinal', 'mixedTrials');

disp(['All data saved to ', filename]);

%% ========== 7) SUMMARY METRICS (PRINT) ==========
phase1N = resultsPhase1.actualTrials;
if isempty(phase1N) || phase1N <= 0
    phase1N = numel(resultsPhase1.liking);
end
phase1Satisfaction = mean(resultsPhase1.liking(1:phase1N), 'omitnan');
phase1Conflict = mean(resultsPhase1.indecision(1:phase1N), 'omitnan');

selfMask = resultsPhaseMixed.type == "self";
algoMask = resultsPhaseMixed.type == "algo";

selfSatisfaction = mean(resultsPhaseMixed.liking(selfMask), 'omitnan');
selfConflict = mean(resultsPhaseMixed.indecision(selfMask), 'omitnan');

algoSatisfaction = mean(resultsPhaseMixed.liking(algoMask), 'omitnan');
algoConflict = mean(resultsPhaseMixed.indecision(algoMask), 'omitnan');

disp('=== Summary Metrics ===');
fprintf('Phase 1 satisfaction mean: %.2f\n', phase1Satisfaction);
fprintf('Mixed self satisfaction mean: %.2f\n', selfSatisfaction);
fprintf('Mixed algo satisfaction mean: %.2f\n', algoSatisfaction);
fprintf('Phase 1 conflict mean: %.2f\n', phase1Conflict);
fprintf('Mixed self conflict mean: %.2f\n', selfConflict);
fprintf('Mixed algo conflict mean: %.2f\n', algoConflict);

disp('=== Experiment Finished Successfully ===');
