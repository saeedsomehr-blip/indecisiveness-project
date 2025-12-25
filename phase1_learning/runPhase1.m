function results = runPhase1(pics, allowedPairs, nItems, nTrials)
% runPhase1  (FINAL VERSION WITH EARLY STOPPING)
% ----------------------------------------------------------------------
% Phase 1 – Adaptive Preference Learning
%
% The phase runs until:
%   (1) max number of trials is reached, OR
%   (2) the model becomes confident enough (early stopping), OR
%   (3) no pairs remain in either category.
%
% Inputs:
%   pics         : struct containing image paths per category
%                  pics.backpack.paths{1..nItems}
%                  pics.notebook.paths{1..nItems}
%
%   allowedPairs : struct with allowed comparison pairs per category
%                  allowedPairs.backpack = [Kx2 pairs]
%                  allowedPairs.notebook = [Kx2 pairs]
%
%   nItems       : number of items per category (e.g., 7)
%   nTrials      : maximum number of trials allowed
%
% Output:
%   results      : trial-level data + model history + final model
% ----------------------------------------------------------------------

    categories = {'backpack','notebook'};

    % ===========================
    % Psychtoolbox initialization
    % ===========================
    AssertOpenGL;
    Screen('Preference','SkipSyncTests', 1);
    KbName('UnifyKeyNames');

    screenId = max(Screen('Screens'));
    white    = WhiteIndex(screenId);
    bgColor  = white;

    [win, winRect] = Screen('OpenWindow', screenId, bgColor);
    Screen('TextSize', win, 30);

    cleanupObj = onCleanup(@() Screen('CloseAll'));
    Screen('FillRect', win, white);
    Screen('Flip', win);
    WaitSecs(0.1);

    % Practice trials (clothes)
    runPracticePhase1(win, winRect);

    % Instruction screen
    instr = ['PHASE 1 (You choose)\n\nChoose between the two options.' ...
             '\nUse LEFT and RIGHT arrow keys.' ...
             '\n\nPress SPACE to start.'];
    DrawFormattedText(win, instr, 'center', 'center', [0 0 0], 70, [], [], 1.4);
    Screen('Flip', win);

    KbReleaseWait;
    while true
        [~, ~, kc] = KbCheck;
        % assumes you have checkForEscape.m somewhere in your path
        checkForEscape(kc);

        if kc(KbName('space'))
            KbReleaseWait;
            break;
        end
        WaitSecs(0.01);
    end

    % ===========================
    % Initialize multi-category model
    % ===========================
    model = initMultiCategoryModel(categories, nItems);

    % ===========================
    % Initialize results structure
    % ===========================
    results.trial       = zeros(nTrials,1);
    results.category    = strings(nTrials,1);
    results.i           = zeros(nTrials,1);
    results.j           = zeros(nTrials,1);
    results.winner      = zeros(nTrials,1);
    results.liking      = NaN(nTrials,1);
    results.indecision  = NaN(nTrials,1);

    results.rtChoice     = NaN(nTrials,1);
    results.rtLiking     = NaN(nTrials,1);
    results.rtIndecision = NaN(nTrials,1);

    results.muHistory_backpack      = zeros(nItems, nTrials);
    results.sigmaHistory_backpack   = zeros(nItems, nTrials);
    results.muHistory_notebook      = zeros(nItems, nTrials);
    results.sigmaHistory_notebook   = zeros(nItems, nTrials);

    % ===========================
    % MAIN TRIAL LOOP
    % ===========================
    for t = 1:nTrials

        emptyBack = isempty(allowedPairs.backpack);
        emptyNote = isempty(allowedPairs.notebook);

        % no pairs left in either category → hard stop
        if emptyBack && emptyNote
            disp(['No more allowed pairs. Stopping Phase 1 at trial ', num2str(t-1), '.']);
            results.actualTrials = t - 1;
            break;
        elseif emptyBack
            category = 'notebook';
        elseif emptyNote
            category = 'backpack';
        else
            % 1) Select category via adaptive uncertainty sampling
            category = selectCategory(model, allowedPairs);
        end

        % 2) Select next pair within the chosen category
        [iIdx, jIdx] = selectNextPair(model.(category), allowedPairs.(category));

        % Remove the used pair so it does not repeat
        pairA = [iIdx, jIdx];
        pairB = [jIdx, iIdx];
        removeIdx = all(allowedPairs.(category) == pairA, 2) | ...
                    all(allowedPairs.(category) == pairB, 2);
        allowedPairs.(category)(removeIdx,:) = [];

        % 3) Run one trial
        imgPaths = pics.(category).paths;
        [winnerIdx, liking, indecision, rtChoice, rtLiking, rtIndecision] = ...
            runOneTrial(category, imgPaths, iIdx, jIdx, win, winRect);

        loserIdx = iIdx + jIdx - winnerIdx;

        % 4) Update the model for that category
        model.(category) = updatePreferenceModel( ...
            model.(category), winnerIdx, loserIdx, liking, indecision);

        % 5) Store trial data
        results.trial(t)       = t;
        results.category(t)    = category;
        results.i(t)           = iIdx;
        results.j(t)           = jIdx;
        results.winner(t)      = winnerIdx;
        results.liking(t)      = liking;
        results.indecision(t)  = indecision;
        results.rtChoice(t)     = rtChoice;
        results.rtLiking(t)     = rtLiking;
        results.rtIndecision(t) = rtIndecision;

        results.muHistory_backpack(:,t)    = model.backpack.mu;
        results.sigmaHistory_backpack(:,t) = model.backpack.sigma;
        results.muHistory_notebook(:,t)    = model.notebook.mu;
        results.sigmaHistory_notebook(:,t) = model.notebook.sigma;

        % 6) Early stopping check (multi-category)
        if checkEarlyStopping(model, allowedPairs)
            disp(['** Early stopping at trial ', num2str(t), ...
                  ' — model confidence reached.']);
            results.actualTrials = t;
            break;
        end
    end

    % If loop finished without explicit stopping:
    if ~isfield(results, 'actualTrials')
        results.actualTrials = min(t, nTrials);
    end

    % Final model
    results.modelFinal = model;

    % Summary statistics for QC
    metrics = {'liking','indecision','rtChoice','rtLiking','rtIndecision'};
    for m = 1:numel(metrics)
        name = metrics{m};
        vals = results.(name)(:);
        n = sum(~isnan(vals));
        mu_val = mean(vals,'omitnan');
        sd_val = std(vals,'omitnan');

        if n > 0
            sem = sd_val / sqrt(n);
            ci = mu_val + 1.96 * sem * [-1 1];
        else
            ci = [NaN NaN];
        end

        results.stats.(name).mean = mu_val;
        results.stats.(name).std  = sd_val;
        results.stats.(name).ci95 = ci;
        results.stats.(name).n    = n;
    end
end
