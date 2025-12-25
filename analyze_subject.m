%% analyze_subject.m
% Analyze a single participant file (trial-level + summary).

clear; clc;

% Inputs
analysisFolder = 'analysis_outputs';

if ~exist(analysisFolder, 'dir')
    mkdir(analysisFolder);
end

[matFile, matDir] = uigetfile('experiment_data_*.mat', 'Select subject MAT file');
if isequal(matFile, 0)
    error('No file selected.');
end
matPath = fullfile(matDir, matFile);

S = load(matPath, 'frostScore', 'resultsPhaseMixed', 'mixedTrials', 'modelFinal');

frostScore = S.frostScore;
R = S.resultsPhaseMixed;
M = S.mixedTrials;
modelFinal = S.modelFinal;

nTrials = numel(M);

[~, baseName, ext] = fileparts(matPath);
participantName = string([baseName ext]);

condition  = strings(nTrials,1);
category   = strings(nTrials,1);
liking   = zeros(nTrials,1);
trial_indecision = zeros(nTrials,1);
trial_index = (1:nTrials)';
chosenItem = NaN(nTrials,1);
shownPair = strings(nTrials,1);
rtChoice = NaN(nTrials,1);
rtLiking = NaN(nTrials,1);
rtIndecision = NaN(nTrials,1);
matchAgreement = NaN(nTrials,1);
participantChoice = NaN(nTrials,1);
algoChoice = NaN(nTrials,1);
algoCorrect = NaN(nTrials,1);
difficulty = NaN(nTrials,1);
pairId = strings(nTrials,1);
leftItem = NaN(nTrials,1);
rightItem = NaN(nTrials,1);
participantChoiceSide = strings(nTrials,1);

for t = 1:nTrials
    condition(t)        = M(t).type;
    category(t)         = M(t).category;
    liking(t)     = R.liking(t);
    trial_indecision(t) = R.indecision(t);

    if isfield(M, 'pair')
        pairVal = M(t).pair;
        if numel(pairVal) >= 2
            shownPair(t) = string(sprintf('%d-%d', pairVal(1), pairVal(2)));
            a = min(pairVal(1), pairVal(2));
            b = max(pairVal(1), pairVal(2));
            pairId(t) = string(sprintf('%s_%d_%d', char(category(t)), a, b));
        end
    elseif isfield(M, 'i') && isfield(M, 'j')
        shownPair(t) = string(sprintf('%d-%d', M(t).i, M(t).j));
        a = min(M(t).i, M(t).j);
        b = max(M(t).i, M(t).j);
        pairId(t) = string(sprintf('%s_%d_%d', char(category(t)), a, b));
    end

    if isfield(modelFinal, char(category(t)))
        muCat = modelFinal.(char(category(t))).mu;
        if isfield(M, 'pair')
            pairVal = M(t).pair;
            if numel(pairVal) >= 2
                difficulty(t) = abs(muCat(pairVal(1)) - muCat(pairVal(2)));
            end
        end
    end
end

if isfield(R, 'chosenItem')
    chosenItem = R.chosenItem(:);
elseif isfield(R, 'winner')
    chosenItem = R.winner(:);
end
if isfield(R, 'rtChoice')
    rtChoice = R.rtChoice(:);
end
if isfield(R, 'rtLiking')
    rtLiking = R.rtLiking(:);
end
if isfield(R, 'rtIndecision')
    rtIndecision = R.rtIndecision(:);
end
if isfield(R, 'matchAgreement')
    matchAgreement = R.matchAgreement(:);
end
if isfield(R, 'participantChoice')
    participantChoice = R.participantChoice(:);
end
if isfield(R, 'algoChoice')
    algoChoice = R.algoChoice(:);
end
if isfield(R, 'algoCorrect')
    algoCorrect = R.algoCorrect(:);
end
if isfield(R, 'leftIdx')
    leftItem = R.leftIdx(:);
end
if isfield(R, 'rightIdx')
    rightItem = R.rightIdx(:);
end

hasSide = ~isnan(participantChoice) & ~isnan(leftItem) & ~isnan(rightItem);
participantChoiceSide(hasSide & participantChoice == leftItem) = "left";
participantChoiceSide(hasSide & participantChoice == rightItem) = "right";
participantChoiceSide(hasSide & participantChoice ~= leftItem & participantChoice ~= rightItem) = "other";

frostCol = frostScore * ones(nTrials,1);

Ttrials = table(repmat(participantName, nTrials, 1), condition, category, trial_index, ...
             liking, trial_indecision, frostCol, chosenItem, shownPair, leftItem, rightItem, participantChoiceSide, ...
             rtChoice, rtLiking, rtIndecision, matchAgreement, participantChoice, algoChoice, algoCorrect, difficulty, pairId, ...
             'VariableNames', {'participant','condition','category','trial_index', ...
                               'liking','trial_indecision','frost','chosenItem','shownPair','leftItem','rightItem','participantChoiceSide', ...
                               'rtChoice','rtLiking','rtIndecision','matchAgreement','participantChoice','algoChoice','algoCorrect','difficulty','pairId'});

Ttrials.participant = categorical(Ttrials.participant);
Ttrials.condition   = categorical(Ttrials.condition, {'self','algo'});
Ttrials.category    = categorical(Ttrials.category);
Ttrials.pairId      = categorical(Ttrials.pairId);

Ttrials.matchChoice = ones(nTrials,1);
algoMask = Ttrials.condition == 'algo';
maskHasAcc = algoMask & ~isnan(Ttrials.algoCorrect);
Ttrials.matchChoice(maskHasAcc) = Ttrials.algoCorrect(maskHasAcc);

selfMask = Ttrials.condition == 'self';
if any(~isnan(Ttrials.algoCorrect(algoMask)))
    algoMatchMask = Ttrials.condition == 'algo' & Ttrials.algoCorrect == 1;
else
    algoMatchMask = Ttrials.condition == 'algo';
end
selfVals = Ttrials.liking(selfMask);
algoVals = Ttrials.liking(algoMatchMask);

mean_self = mean(selfVals, 'omitnan');
mean_algo = mean(algoVals, 'omitnan');
mean_ind_self = mean(Ttrials.trial_indecision(Ttrials.condition == 'self'), 'omitnan');
mean_ind_algo = mean(Ttrials.trial_indecision(Ttrials.condition == 'algo'), 'omitnan');

sd_self = std(selfVals, 'omitnan');
sd_algo = std(algoVals, 'omitnan');

delta = mean_algo - mean_self;
delta_ind = mean_ind_algo - mean_ind_self;

n_valid = sum(~isnan(Ttrials.liking) & (selfMask | algoMatchMask));
n_self = sum(selfMask);
n_algo = sum(algoMatchMask);
n_algo_total = sum(Ttrials.condition == 'algo');
n_backpack = sum(Ttrials.category == 'backpack');
n_notebook = sum(Ttrials.category == 'notebook');

se_delta = NaN;
ci95_low = NaN;
ci95_high = NaN;
perm_p = NaN;
if n_self > 0 && n_algo > 0
    [ci95_low, ci95_high, se_delta] = bootstrapDiff(selfVals, algoVals, 2000);
    perm_p = permTestDiff(selfVals, algoVals, 5000);
end

algoAcc = mean(Ttrials.algoCorrect(Ttrials.condition == 'algo'), 'omitnan');

% Indecision x condition effect on liking (within-subject regression)
indecision_interaction_p = NaN;
indecision_interaction_beta = NaN;
indecision_main_p = NaN;
indecision_main_beta = NaN;
condition_beta = NaN;
condition_p = NaN;
try
    modelTbl = table(Ttrials.liking, Ttrials.trial_indecision, Ttrials.condition, Ttrials.matchChoice, ...
        'VariableNames', {'liking','trial_indecision','condition','matchChoice'});
    if any(~isnan(Ttrials.algoCorrect(algoMask)))
        modelTbl = modelTbl(modelTbl.matchChoice == 1, :);
    end
    lm = fitlm(modelTbl, 'liking ~ condition * trial_indecision');
    coeffs = lm.Coefficients;
    if any(strcmp(coeffs.Properties.RowNames, 'trial_indecision'))
        indecision_main_beta = coeffs{'trial_indecision','Estimate'};
        indecision_main_p = coeffs{'trial_indecision','pValue'};
    end
    if any(strcmp(coeffs.Properties.RowNames, 'condition_algo'))
        condition_beta = coeffs{'condition_algo','Estimate'};
        condition_p = coeffs{'condition_algo','pValue'};
    end
    interName = 'condition_algo:trial_indecision';
    if any(strcmp(coeffs.Properties.RowNames, interName))
        indecision_interaction_beta = coeffs{interName,'Estimate'};
        indecision_interaction_p = coeffs{interName,'pValue'};
    end
catch
    indecision_interaction_p = NaN;
end

Tsummary = table(participantName, frostScore, mean_self, mean_algo, delta, ...
    sd_self, sd_algo, se_delta, ci95_low, ci95_high, perm_p, algoAcc, ...
    mean_ind_self, mean_ind_algo, delta_ind, ...
    n_valid, n_self, n_algo, n_algo_total, n_backpack, n_notebook, ...
    'VariableNames', {'participant','frost','mean_self','mean_algo','delta', ...
    'sd_self','sd_algo','se_delta','ci95_low','ci95_high','perm_p','algo_accuracy', ...
    'mean_ind_self','mean_ind_algo','delta_ind', ...
    'n_valid','n_self','n_algo','n_algo_total','n_backpack','n_notebook'});

Tstats = table(participantName, perm_p, ...
    indecision_main_beta, indecision_main_p, ...
    condition_beta, condition_p, ...
    indecision_interaction_beta, indecision_interaction_p, ...
    'VariableNames', {'participant','perm_p', ...
    'indecision_beta','indecision_p', ...
    'condition_beta','condition_p', ...
    'indecision_condition_beta','indecision_condition_p'});

outName = sanitizeFilenameLocal(char(participantName));
outPath = fullfile(analysisFolder, ['analysis_' outName '.xlsx']);

try
    writetable(Ttrials, outPath, 'Sheet', 'trials');
    writetable(Tsummary, outPath, 'Sheet', 'summary');
    writetable(Tstats, outPath, 'Sheet', 'stats');
catch ME
    warning('Could not write Excel for %s: %s', participantName, ME.message);
end

function out = sanitizeFilenameLocal(val)
    if isstring(val)
        val = char(val);
    end
    out = regexprep(strtrim(val), '[^A-Za-z0-9_-]', '_');
    if isempty(out)
        out = 'participant';
    end
end

function [ciLow, ciHigh, se, bootDist] = bootstrapDiff(a, b, nBoot)
    if nargin < 3 || isempty(nBoot)
        nBoot = 2000;
    end
    a = a(:); b = b(:);
    a = a(~isnan(a));
    b = b(~isnan(b));
    if isempty(a) || isempty(b)
        ciLow = NaN; ciHigh = NaN; se = NaN; bootDist = [];
        return;
    end
    nA = numel(a);
    nB = numel(b);
    bootDist = NaN(nBoot,1);
    for i = 1:nBoot
        aS = a(randi(nA, nA, 1));
        bS = b(randi(nB, nB, 1));
        bootDist(i) = mean(bS, 'omitnan') - mean(aS, 'omitnan');
    end
    se = std(bootDist, 'omitnan');
    ci = prctile(bootDist, [2.5 97.5]);
    ciLow = ci(1);
    ciHigh = ci(2);
end

function p = permTestDiff(a, b, nPerm)
    if nargin < 3 || isempty(nPerm)
        nPerm = 5000;
    end
    a = a(:); b = b(:);
    a = a(~isnan(a));
    b = b(~isnan(b));
    if isempty(a) || isempty(b)
        p = NaN;
        return;
    end
    nA = numel(a);
    nB = numel(b);
    obs = mean(b, 'omitnan') - mean(a, 'omitnan');
    pool = [a; b];
    count = 0;
    for i = 1:nPerm
        idx = randperm(nA + nB);
        aS = pool(idx(1:nA));
        bS = pool(idx(nA+1:end));
        d = mean(bS, 'omitnan') - mean(aS, 'omitnan');
        if abs(d) >= abs(obs)
            count = count + 1;
        end
    end
    p = (count + 1) / (nPerm + 1);
end
