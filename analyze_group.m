%% analyze_group.m
% Group-level analysis across participants.

clear; clc;

% Inputs
dataFolders = {'.', 'data_mat', 'experiment_data'};
analysisFolder = 'analysis_outputs';

if ~exist(analysisFolder, 'dir')
    mkdir(analysisFolder);
end

files = [];
dataFolder = '';
for d = 1:numel(dataFolders)
    probe = dir(fullfile(dataFolders{d}, 'experiment_data_*.mat'));
    if ~isempty(probe)
        dataFolder = dataFolders{d};
        files = probe;
        break;
    end
end

if isempty(files)
    error('No experiment_data_*.mat files found in: %s', strjoin(dataFolders, ', '));
end

allRows = [];

for f = 1:numel(files)
    matPath = fullfile(dataFolder, files(f).name);
    S = load(matPath, 'frostScore', 'resultsPhaseMixed', 'mixedTrials', 'modelFinal');

    frostScore = S.frostScore;
    R = S.resultsPhaseMixed;
    M = S.mixedTrials;
    modelFinal = S.modelFinal;

    nTrials = numel(M);

    thisPID = repmat(string(files(f).name), nTrials, 1);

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

    Tsub = table(thisPID, condition, category, trial_index, ...
                 liking, trial_indecision, frostCol, chosenItem, shownPair, leftItem, rightItem, participantChoiceSide, ...
                 rtChoice, rtLiking, rtIndecision, matchAgreement, participantChoice, algoChoice, algoCorrect, difficulty, pairId, ...
                 'VariableNames', {'participant','condition','category','trial_index', ...
                                   'liking','trial_indecision','frost','chosenItem','shownPair','leftItem','rightItem','participantChoiceSide', ...
                                   'rtChoice','rtLiking','rtIndecision','matchAgreement','participantChoice','algoChoice','algoCorrect','difficulty','pairId'});

    allRows = [allRows; Tsub]; %#ok<AGROW>
end

% Prepare dataframe

% Group-level dataset

df = allRows;

df.participant = categorical(df.participant);

df.condition   = categorical(df.condition, {'self','algo'});

df.category    = categorical(df.category);

df.pairId      = categorical(df.pairId);

df.matchChoice = ones(height(df),1);
algoMask = df.condition == 'algo';
maskHasAcc = algoMask & ~isnan(df.algoCorrect);
df.matchChoice(maskHasAcc) = df.algoCorrect(maskHasAcc);

% Logit transform for bounded outcomes (0..100).
epsVal = 1e-4;
like01 = df.liking / 100;
like01 = min(max(like01, epsVal), 1 - epsVal);
df.logit_liking = log(like01 ./ (1 - like01));

ind01 = df.trial_indecision / 100;
ind01 = min(max(ind01, epsVal), 1 - epsVal);
df.logit_indecision = log(ind01 ./ (1 - ind01));

muF = mean(df.frost);
sdF = std(df.frost);

if sdF == 0 || isnan(sdF)
    df.zFrost = zeros(size(df.frost));
    modelFormulaSat = 'logit_liking ~ condition + category + trial_index + difficulty + (1 + condition|participant) + (1|pairId)';
    modelFormulaInd = 'logit_indecision ~ condition + category + trial_index + difficulty + (1 + condition|participant) + (1|pairId)';
    modelFormulaMed = 'logit_liking ~ condition + logit_indecision + category + trial_index + difficulty + (1 + condition|participant) + (1|pairId)';
    modelFormulaMedInd = 'logit_indecision ~ condition + category + trial_index + difficulty + (1 + condition|participant) + (1|pairId)';
else
    df.zFrost = (df.frost - muF) / sdF;
    modelFormulaSat = 'logit_liking ~ condition * zFrost + category + trial_index + difficulty + (1 + condition|participant) + (1|pairId)';
    modelFormulaInd = 'logit_indecision ~ condition * zFrost + category + trial_index + difficulty + (1 + condition|participant) + (1|pairId)';
    modelFormulaMed = 'logit_liking ~ condition * zFrost + logit_indecision * zFrost + category + trial_index + difficulty + (1 + condition|participant) + (1|pairId)';
    modelFormulaMedInd = 'logit_indecision ~ condition * zFrost + category + trial_index + difficulty + (1 + condition|participant) + (1|pairId)';
end

disp('Preview of group dataset:');
disp(head(df));

%% Mixed-effects models

dfBase = rmmissing(df, 'DataVariables', {'logit_liking','logit_indecision','difficulty'});
dfSat = rmmissing(dfBase(dfBase.matchChoice == 1, :), 'DataVariables', {'logit_liking'});
dfInd = rmmissing(dfBase, 'DataVariables', {'logit_indecision'});
dfMed = rmmissing(dfBase(dfBase.matchChoice == 1, :), 'DataVariables', {'logit_liking','logit_indecision'});

lme = [];
lme_anova = [];
try
    lme = fitlme(dfSat, modelFormulaSat);
    lme_anova = anova(lme);
catch ME
    warnException('analyze_group:FitLikingLME', ME);
end

disp('==== Mixed Model Results (Liking) ====');
if ~isempty(lme)
    disp(lme);
    disp(lme_anova);
end

lme_ind = [];
lme_ind_anova = [];
try
    lme_ind = fitlme(dfInd, modelFormulaInd);
    lme_ind_anova = anova(lme_ind);
catch ME
    warnException('analyze_group:FitIndecisionLME', ME);
end

%% Residual diagnostics (liking + indecision)

diagSat = [];
diagInd = [];
try
    if ~isempty(lme)
        diagSat = buildResidualDiagnostics(lme, 'liking');
    end
    if ~isempty(lme_ind)
        diagInd = buildResidualDiagnostics(lme_ind, 'indecision');
    end
catch ME
    warnException('analyze_group:ResidualDiagnostics', ME);
end

%% Moderated mediation (condition -> indecision -> liking, moderated by zFrost)

medModelInd = [];
medModelSat = [];
mediationTable = [];
mediationBoot = [];
try
    if ~isempty(dfMed)
        medModelInd = fitlme(dfMed, modelFormulaMedInd);
        medModelSat = fitlme(dfMed, modelFormulaMed);

        zLevels = [-1 0 1];
        [a0, a1] = getCoefPair(medModelInd, 'condition_algo', {'condition_algo:zFrost','zFrost:condition_algo'});
        [b0, b1] = getCoefPair(medModelSat, 'logit_indecision', {'logit_indecision:zFrost','zFrost:logit_indecision'});
        [c0, c1] = getCoefPair(medModelSat, 'condition_algo', {'condition_algo:zFrost','zFrost:condition_algo'});

        aEff = a0 + a1 .* zLevels;
        bEff = b0 + b1 .* zLevels;
        indirect = aEff .* bEff;
        direct = c0 + c1 .* zLevels;

        mediationTable = table(zLevels', aEff', bEff', indirect', direct', ...
            'VariableNames', {'zFrost','a_effect','b_effect','indirect_effect','direct_effect'});

        bootN = 2000;
        mediationBoot = bootstrapMediation(medModelInd, medModelSat, zLevels, bootN);
    end
catch ME
    warnException('analyze_group:ModeratedMediation', ME);
end

%% Match agreement model (algorithm trials only)

matchCoeffs = [];
try
    dfAlgo = dfBase(dfBase.condition == 'algo', :);
    dfAlgo = dfAlgo(~isnan(dfAlgo.matchAgreement), :);
    if ~isempty(dfAlgo)
        matchOrdinal = dfAlgo.matchAgreement;
        matchOrdinal(matchOrdinal == -1) = 1;
        matchOrdinal(matchOrdinal == 0) = 2;
        matchOrdinal(matchOrdinal == 1) = 3;

        X = [];
        xNames = {};
        if ~(sdF == 0 || isnan(sdF))
            X = [X dfAlgo.zFrost];
            xNames = [xNames {'zFrost'}];
        end

        X = [X dfAlgo.trial_index dfAlgo.difficulty];
        xNames = [xNames {'trial_index','difficulty'}];

        [catD, catNames] = makeDummies(dfAlgo.category, 'category');
        X = [X catD];
        xNames = [xNames catNames];

        [partD, partNames] = makeDummies(dfAlgo.participant, 'participant');
        X = [X partD];
        xNames = [xNames partNames];

        [pairD, pairNames] = makeDummies(dfAlgo.pairId, 'pairId');
        X = [X pairD];
        xNames = [xNames pairNames];

        [b, ~, stats] = mnrfit(X, matchOrdinal, 'Model', 'ordinal');
        nThresh = numel(unique(matchOrdinal)) - 1;
        threshNames = arrayfun(@(i) sprintf('threshold_%d', i), 1:nThresh, 'UniformOutput', false);
        coefNames = [threshNames, xNames];
        matchCoeffs = table(string(coefNames)', b, stats.se, stats.t, stats.p, ...
            'VariableNames', {'term','estimate','se','tstat','pvalue'});
    end
catch ME
    warnException('analyze_group:FitMatchAgreementOrdinal', ME);
end

disp('==== Mixed Model Results (Indecision) ====');
if ~isempty(lme_ind)
    disp(lme_ind);
    disp(lme_ind_anova);
end

disp('==== Residual Diagnostics ====');
if ~isempty(diagSat)
    disp(diagSat);
end
if ~isempty(diagInd)
    disp(diagInd);
end

disp('==== Moderated Mediation (Latent Scale) ====');
if ~isempty(mediationTable)
    disp(mediationTable);
end
if ~isempty(mediationBoot)
    disp(mediationBoot);
end

disp('==== Ordinal Model Results (Match Agreement) ====');
if ~isempty(matchCoeffs)
    disp(matchCoeffs);
end

%% Per-subject summary

participants = categories(df.participant);

nP = numel(participants);

subID  = strings(nP,1);

frost  = zeros(nP,1);

mean_self = zeros(nP,1);
mean_algo = zeros(nP,1);
sd_self = zeros(nP,1);
sd_algo = zeros(nP,1);
se_delta = NaN(nP,1);
ci95_low = NaN(nP,1);
ci95_high = NaN(nP,1);
perm_p = NaN(nP,1);

delta  = zeros(nP,1);

mean_ind_self = zeros(nP,1);
mean_ind_algo = zeros(nP,1);

delta_ind = zeros(nP,1);

n_valid = zeros(nP,1);
n_self = zeros(nP,1);
n_algo = zeros(nP,1);
n_algo_total = zeros(nP,1);
n_backpack = zeros(nP,1);
n_notebook = zeros(nP,1);
algo_acc = NaN(nP,1);

for k = 1:nP
    pid = participants{k};
    subID(k) = pid;

    idx = df.participant == pid;
    subTable = df(idx,:);

    frost(k) = mean(subTable.frost);

    selfMask = subTable.condition == 'self';
    algoMask = subTable.condition == 'algo';
    if any(~isnan(subTable.algoCorrect(algoMask)))
        algoMatchMask = subTable.condition == 'algo' & subTable.algoCorrect == 1;
    else
        algoMatchMask = subTable.condition == 'algo';
    end
    selfVals = subTable.liking(selfMask);
    algoVals = subTable.liking(algoMatchMask);

    mean_self(k) = mean(selfVals, 'omitnan');
    mean_algo(k) = mean(algoVals, 'omitnan');

    sd_self(k) = std(selfVals, 'omitnan');
    sd_algo(k) = std(algoVals, 'omitnan');

    mean_ind_self(k) = mean(subTable.trial_indecision(subTable.condition == 'self'), 'omitnan');
    mean_ind_algo(k) = mean(subTable.trial_indecision(subTable.condition == 'algo'), 'omitnan');

    delta(k) = mean_algo(k) - mean_self(k);
    delta_ind(k) = mean_ind_algo(k) - mean_ind_self(k);

    n_valid(k) = sum(~isnan(subTable.liking) & (selfMask | algoMatchMask));
    n_self(k) = sum(selfMask);
    n_algo(k) = sum(algoMatchMask);
    n_algo_total(k) = sum(subTable.condition == 'algo');
    n_backpack(k) = sum(subTable.category == 'backpack');
    n_notebook(k) = sum(subTable.category == 'notebook');
    algo_acc(k) = mean(subTable.algoCorrect(subTable.condition == 'algo'), 'omitnan');

    if n_self(k) > 0 && n_algo(k) > 0
        [ci95_low(k), ci95_high(k), se_delta(k)] = bootstrapDiff(selfVals, algoVals, 2000);
        perm_p(k) = permTestDiff(selfVals, algoVals, 5000);
    end
end

Tsub = table(subID, frost, mean_self, mean_algo, delta, ...
    sd_self, sd_algo, se_delta, ci95_low, ci95_high, perm_p, algo_acc, ...
    mean_ind_self, mean_ind_algo, delta_ind, ...
    n_valid, n_self, n_algo, n_algo_total, n_backpack, n_notebook, ...
    'VariableNames', {'participant','frost','mean_self','mean_algo','delta', ...
    'sd_self','sd_algo','se_delta','ci95_low','ci95_high','perm_p','algo_accuracy', ...
    'mean_ind_self','mean_ind_algo','delta_ind', ...
    'n_valid','n_self','n_algo','n_algo_total','n_backpack','n_notebook'});

Tdelta = makeDeltaSummary(delta, 'delta_liking');
Tdelta_ind = makeDeltaSummary(delta_ind, 'delta_indecision');

%% Excel outputs

allOutPath = fullfile(analysisFolder, 'analysis_all.xlsx');
try
    writeTableSafe(df, allOutPath, 'trials');
    writeTableSafe(Tsub, allOutPath, 'summary');
    writeTableSafe(Tdelta, allOutPath, 'delta_summary');
    writeTableSafe(Tdelta_ind, allOutPath, 'delta_ind_summary');
    if ~isempty(lme)
        writeTableSafe(lme.Coefficients, allOutPath, 'lme_liking');
    end
    writeTableSafe(lme_anova, allOutPath, 'anova_liking');
    if ~isempty(lme_ind)
        writeTableSafe(lme_ind.Coefficients, allOutPath, 'lme_indecision');
    end
    writeTableSafe(lme_ind_anova, allOutPath, 'anova_indecision');
    if ~isempty(diagSat)
        writeTableSafe(diagSat, allOutPath, 'diag_liking');
    end
    if ~isempty(diagInd)
        writeTableSafe(diagInd, allOutPath, 'diag_indecision');
    end
    if ~isempty(medModelInd)
        writeTableSafe(medModelInd.Coefficients, allOutPath, 'mediation_m');
    end
    if ~isempty(medModelSat)
        writeTableSafe(medModelSat.Coefficients, allOutPath, 'mediation_y');
    end
    if ~isempty(mediationTable)
        writeTableSafe(mediationTable, allOutPath, 'mediation_summary');
    end
    if ~isempty(mediationBoot)
        writeTableSafe(mediationBoot, allOutPath, 'mediation_bootstrap');
    end
    if ~isempty(matchCoeffs)
        writeTableSafe(matchCoeffs, allOutPath, 'match_ordinal');
    end
catch ME
    warnException('analyze_group:WriteCombinedExcel', ME);
end

%% Per-participant Excel outputs

for k = 1:nP
    pid = participants{k};
    idx = df.participant == pid;
    subTrials = df(idx,:);
    subSummary = Tsub(k,:);

    outName = sanitizeFilenameLocal(char(pid));
    outPath = fullfile(analysisFolder, ['analysis_' outName '.xlsx']);
    try
        writetable(subTrials, outPath, 'Sheet', 'trials');
        writetable(subSummary, outPath, 'Sheet', 'summary');
    catch ME
        warnException('analyze_group:WriteParticipantExcel', ME);
    end
end

function T = makeDeltaSummary(delta, label)
    n = sum(~isnan(delta));
    mu = mean(delta, 'omitnan');
    sd = std(delta, 'omitnan');
    se = sd / sqrt(n);
    if n > 1
        tcrit = tinv(0.975, n - 1);
        ci = mu + tcrit * se * [-1 1];
    else
        ci = [NaN NaN];
    end

    t = NaN;
    df = NaN;
    p = NaN;
    dz = NaN;
    dz_ci = [NaN NaN];
    try
        [~, p, ~, stats] = ttest(delta, 0);
        t = stats.tstat;
        df = stats.df;
        if sd > 0
            dz = mu / sd;
        end
        try
            ncp_ci = nctinv([0.025 0.975], df, t);
            dz_ci = ncp_ci / sqrt(n);
        catch
            dz_ci = [NaN NaN];
        end
    catch
        p = NaN;
    end

    T = table(string(label), n, mu, sd, se, ci(1), ci(2), t, df, p, dz, dz_ci(1), dz_ci(2), ...
        'VariableNames', {'metric','n','mean','sd','se','ci95_low','ci95_high','t','df','p','dz','dz_ci_low','dz_ci_high'});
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

function writeTableSafe(tbl, outPath, sheetName)
    if istable(tbl) && ~isempty(tbl)
        writetable(tbl, outPath, 'Sheet', sheetName);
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

function T = buildResidualDiagnostics(modelObj, label)
    res = modelObj.Residuals.Raw;
    fitted = modelObj.Fitted;

    n = numel(res);
    mu = mean(res, 'omitnan');
    sd = std(res, 'omitnan');
    sk = skewness(res, 'omitnan');
    ku = kurtosis(res, 'omitnan');

    jb_p = NaN;
    try
        [~, jb_p] = jbtest(res);
    catch
        jb_p = NaN;
    end

    corr_rf = NaN;
    try
        corr_rf = corr(res, fitted, 'Rows', 'complete');
    catch
        corr_rf = NaN;
    end

    T = table(string(label), n, mu, sd, sk, ku, jb_p, corr_rf, ...
        'VariableNames', {'outcome','n','mean_resid','sd_resid','skew','kurtosis','jb_p','corr_resid_fitted'});
end

function [D, names] = makeDummies(catVar, prefix)
    if isempty(catVar)
        D = [];
        names = {};
        return;
    end
    catVar = categorical(catVar);
    levels = categories(catVar);
    if numel(levels) <= 1
        D = [];
        names = {};
        return;
    end
    Dfull = dummyvar(catVar);
    D = Dfull(:,2:end);
    names = strcat(prefix, "_", levels(2:end));
end

function [mainCoef, interCoef] = getCoefPair(modelObj, mainName, interNames)
    mainCoef = 0;
    interCoef = 0;
    if isempty(modelObj)
        return;
    end
    coeffs = modelObj.Coefficients;
    rowNames = coeffs.Properties.RowNames;
    idxMain = strcmp(rowNames, mainName);
    if any(idxMain)
        mainCoef = coeffs{idxMain, 'Estimate'};
    end
    if ischar(interNames)
        interNames = {interNames};
    end
    for k = 1:numel(interNames)
        idxInter = strcmp(rowNames, interNames{k});
        if any(idxInter)
            interCoef = coeffs{idxInter, 'Estimate'};
            break;
        end
    end
end

function bootTbl = bootstrapMediation(medModelInd, medModelSat, zLevels, bootN)
    if nargin < 4 || isempty(bootN)
        bootN = 2000;
    end

    [a0, a1, covA, namesA] = getCoefWithCov(medModelInd, 'condition_algo', {'condition_algo:zFrost','zFrost:condition_algo'});
    [b0, b1, covB, namesB] = getCoefWithCov(medModelSat, 'logit_indecision', {'logit_indecision:zFrost','zFrost:logit_indecision'});
    [c0, c1, covC, namesC] = getCoefWithCov(medModelSat, 'condition_algo', {'condition_algo:zFrost','zFrost:condition_algo'});

    if any(isnan([a0 a1 b0 b1 c0 c1]))
        bootTbl = table();
        return;
    end

    if isempty(covA), covA = diag([0 0]); end
    if isempty(covB), covB = diag([0 0]); end
    if isempty(covC), covC = diag([0 0]); end

    rng('default');
    sampA = mvnrnd([a0 a1], covA, bootN);
    sampB = mvnrnd([b0 b1], covB, bootN);
    sampC = mvnrnd([c0 c1], covC, bootN);

    aEff = sampA(:,1) + sampA(:,2) .* zLevels;
    bEff = sampB(:,1) + sampB(:,2) .* zLevels;
    indirect = aEff .* bEff;
    direct = sampC(:,1) + sampC(:,2) .* zLevels;

    bootTbl = summarizeBoot(zLevels, indirect, direct, namesA, namesB, namesC);
end

function T = summarizeBoot(zLevels, indirect, direct, namesA, namesB, namesC)
    nZ = numel(zLevels);
    rows = [];
    aTerms = strjoin(namesA, ',');
    bTerms = strjoin(namesB, ',');
    cTerms = strjoin(namesC, ',');
    for k = 1:nZ
        ind = indirect(:,k);
        dir = direct(:,k);
        mu_ind = mean(ind, 'omitnan');
        mu_dir = mean(dir, 'omitnan');
        ci_ind = prctile(ind, [2.5 97.5]);
        ci_dir = prctile(dir, [2.5 97.5]);
        row = table(zLevels(k), mu_ind, ci_ind(1), ci_ind(2), mu_dir, ci_dir(1), ci_dir(2), ...
            string(aTerms), string(bTerms), string(cTerms), ...
            "VariableNames", {'zFrost','indirect_mean','indirect_ci_low','indirect_ci_high', ...
                              'direct_mean','direct_ci_low','direct_ci_high', ...
                              'a_terms','b_terms','c_terms'});
        rows = [rows; row]; %#ok<AGROW>
    end
    T = rows;
end

function [mainCoef, interCoef, covMat, names] = getCoefWithCov(modelObj, mainName, interNames)
    mainCoef = NaN;
    interCoef = NaN;
    covMat = [];
    names = {};

    if isempty(modelObj)
        return;
    end

    coeffs = modelObj.Coefficients;
    rowNames = coeffs.Properties.RowNames;
    if ischar(interNames)
        interNames = {interNames};
    end

    idxMain = find(strcmp(rowNames, mainName), 1);
    idxInter = [];
    for k = 1:numel(interNames)
        idxInter = find(strcmp(rowNames, interNames{k}), 1);
        if ~isempty(idxInter)
            break;
        end
    end

    if ~isempty(idxMain)
        mainCoef = coeffs{idxMain, 'Estimate'};
    end
    if ~isempty(idxInter)
        interCoef = coeffs{idxInter, 'Estimate'};
    else
        interCoef = 0;
    end

    if ~isempty(idxMain) && ~isempty(idxInter)
        covAll = modelObj.CoefficientCovariance;
        covMat = covAll([idxMain idxInter],[idxMain idxInter]);
        names = rowNames([idxMain idxInter]);
    elseif ~isempty(idxMain)
        covAll = modelObj.CoefficientCovariance;
        covMat = covAll(idxMain, idxMain);
        covMat = [covMat 0; 0 0];
        names = rowNames(idxMain);
    else
        covMat = [];
    end
end

function warnException(defaultId, ME)
    id = ME.identifier;
    if isempty(id)
        id = defaultId;
    end
    warning(id, '%s', ME.message);
end
