function results = runPhaseMixed(mixed, modelFinal, pics, rtDelay)
% runPhaseMixed
% ---------------------------------------------------------
% Run full Mixed Phase (Self + Algorithm)
%
% Inputs:
%   mixed       : trial list (output of generateMixedTrials)
%   modelFinal  : output of phase 1 (has model.backpack and model.notebook)
%   pics        : image path
%
% Output:
%   results  : struct containing all trial info
%
% ---------------------------------------------------------

    if nargin < 4 || isempty(rtDelay)
        rtDelay = 0;
    end

    nTrials = length(mixed);

    results.trial = (1:nTrials)';
    results.category = strings(nTrials,1);
    results.type     = strings(nTrials,1);
    results.i        = zeros(nTrials,1);
    results.j        = zeros(nTrials,1);
    results.choice   = NaN(nTrials,1);  % only for self trials
    results.liking   = zeros(nTrials,1);
    results.indecision = zeros(nTrials,1);
    results.satisfaction = zeros(nTrials,1);
    results.algoChoice = NaN(nTrials,1);
    results.rtChoice     = NaN(nTrials,1);
    results.rtLiking     = NaN(nTrials,1);
    results.rtIndecision = NaN(nTrials,1);
    results.matchAgreement = NaN(nTrials,1); % -1 No, 0 Neutral, 1 Yes (only algo trials)
    results.rtMatchAgreement = NaN(nTrials,1);

    AssertOpenGL;
    Screen('Preference','SkipSyncTests', 1);
    KbName('UnifyKeyNames');
    screenId = max(Screen('Screens'));
    white = WhiteIndex(screenId);
    bgColor = white;
    [win, winRect] = Screen('OpenWindow', screenId, bgColor);
    Screen('TextSize', win, 30);
    cleanupObj = onCleanup(@() Screen('CloseAll'));
    Screen('FillRect', win, white);
    Screen('Flip', win);
    WaitSecs(0.1);

    % Practice trials (clothes)
    runPracticePhaseMixed(win, winRect, rtDelay);

    % Instruction screen (space to continue)
    instr = ['Next part: Sometimes YOU will choose, sometimes the COMPUTER will suggest.' ...
             '\nOn each trial:' ...
             '\n1) You see two options and either choose, or the computer suggests.' ...
             '\n2) If YOU choose, you rate how hard it was to choose.' ...
             '\n3) Then you rate how much you like the final choice.' ...
             '\n\nPress SPACE to start.'];
    DrawFormattedText(win, instr, 'center', 'center', [0 0 0], 70, [], [], 1.4);
    Screen('Flip', win);
    KbReleaseWait;
    while true
        [~, ~, kc] = KbCheck;
        if kc(KbName('space')), KbReleaseWait; break; end
        checkForEscape(kc);
        WaitSecs(0.01);
    end

    for t = 1:nTrials
        entry = mixed(t);

        cat = entry.category;
        pair = entry.pair;

        iIdx = pair(1);
        jIdx = pair(2);

        results.category(t) = cat;
        results.type(t) = entry.type;
        results.i(t) = iIdx;
        results.j(t) = jIdx;

        % image path for current category
        imgPaths = pics.(cat).paths;

        if entry.type == "self"

            % run Self trial
            [choice, liking, indecision, rtChoice, rtLiking, rtIndecision] = runSelfTrial(imgPaths, iIdx, jIdx, win, winRect);

            results.choice(t)     = choice;
            results.liking(t)     = liking;
            results.indecision(t) = indecision;
            results.satisfaction(t) = liking;
            results.rtChoice(t)     = rtChoice;
            results.rtLiking(t)     = rtLiking;
            results.rtIndecision(t) = rtIndecision;

        else  % Algorithm type

            % ===== choose algorithm =====
            muCat = modelFinal.(cat).mu;

            if muCat(iIdx) > muCat(jIdx)
                algoChoice = iIdx;
            elseif muCat(iIdx) < muCat(jIdx)
                algoChoice = jIdx;
            else
                if rand < 0.5
                    algoChoice = iIdx;
                else
                    algoChoice = jIdx;
                end
            end

            % run Algorithm trial
            [liking, indecision, matchAgreement, rtLiking, rtIndecision, rtMatch] = runAlgorithmTrial(imgPaths, iIdx, jIdx, algoChoice, win, winRect, rtDelay);

            results.algoChoice(t) = algoChoice;
            results.liking(t)     = liking;
            results.indecision(t) = indecision;
            results.satisfaction(t) = liking;
            results.rtLiking(t)     = rtLiking;
            results.rtIndecision(t) = rtIndecision;
            results.matchAgreement(t) = matchAgreement;
            results.rtMatchAgreement(t) = rtMatch;
        end
    end

    % === Aggregate means per phase type ===
    selfMask = results.type == "self";
    algoMask = results.type == "algo";

    results.means.self.liking       = mean(results.liking(selfMask), 'omitnan');
    results.means.self.indecision   = mean(results.indecision(selfMask), 'omitnan');
    results.means.self.satisfaction = mean(results.satisfaction(selfMask), 'omitnan');
    results.means.self.rtChoice     = mean(results.rtChoice(selfMask), 'omitnan');
    results.means.self.rtLiking     = mean(results.rtLiking(selfMask), 'omitnan');
    results.means.self.rtIndecision = mean(results.rtIndecision(selfMask), 'omitnan');

    results.means.algo.liking       = mean(results.liking(algoMask), 'omitnan');
    results.means.algo.indecision   = mean(results.indecision(algoMask), 'omitnan');
    results.means.algo.satisfaction = mean(results.satisfaction(algoMask), 'omitnan');
    results.means.algo.rtChoice     = mean(results.rtChoice(algoMask), 'omitnan'); % expected NaN
    results.means.algo.rtLiking     = mean(results.rtLiking(algoMask), 'omitnan');
    results.means.algo.rtIndecision = mean(results.rtIndecision(algoMask), 'omitnan');
    results.means.algo.matchAgreement = mean(results.matchAgreement(algoMask), 'omitnan');
    results.means.algo.rtMatchAgreement = mean(results.rtMatchAgreement(algoMask), 'omitnan');

end
