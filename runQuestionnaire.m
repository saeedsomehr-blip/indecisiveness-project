function frostScore = runQuestionnaire()
% runQuestionnaire  Display the Frost questionnaire inside Psychtoolbox.

    % Ensure utils (for checkForEscape, etc.) are on path automatically
    addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));

    qPath = fullfile(fileparts(mfilename('fullpath')), 'questionnaires', 'frost_indecisiveness_1993.txt');
    fid = fopen(qPath, 'r');
    questions = textscan(fid,'%s','Delimiter','\n');
    fclose(fid);
    questions = questions{1};

    nQ = length(questions);
    ratings = zeros(nQ,1);

    AssertOpenGL;
    Screen('Preference','SkipSyncTests', 1);
    KbName('UnifyKeyNames');
    screenId = max(Screen('Screens'));
    white = WhiteIndex(screenId);
    black = BlackIndex(screenId);
    [win, winRect] = Screen('OpenWindow', screenId, white);
    Screen('TextSize', win, 24);
    cleanupObj = onCleanup(@() Screen('CloseAll'));
    Screen('FillRect', win, white);
    Screen('Flip', win);
    WaitSecs(0.2);

    % Intro instructions (from old project)
    introTxt = ['Before we begin, please rate how much you agree with each statement.' ...
                '\nUse LEFT/RIGHT to move the slider; Enter to confirm.' ...
                '\n\nPress ENTER to start.'];
    Screen('FillRect', win, white);
    DrawFormattedText(win, introTxt, 'center', 'center', [0 0 0], 70, [], [], 1.6);
    Screen('Flip', win);
    waitForEnterLocal();

    for q = 1:nQ
        ratings(q) = getQuestionnaireRating(win, winRect, questions{q}, q, nQ);
        showFixation(win, winRect, 0.3);
    end

    Screen('FillRect', win, white);
    Screen('Flip', win);
    WaitSecs(0.2);

    % Reverse-score Frost items (1-5 scale)
    % Reverse-keyed items: 2,3,5,6,8,13
    reverseIdx = [2 3 5 6 8 13];
    if numel(ratings) >= max(reverseIdx)
        ratings(reverseIdx) = 6 - ratings(reverseIdx);
    end

    frostScore = sum(ratings);
    delete(cleanupObj);
end

function rating = getQuestionnaireRating(win, winRect, question, idx, total)
% getQuestionnaireRating  Old-project style Likert slider (1-5) with anchors, uniform font size.

    if isempty(winRect)
        winRect = Screen('Rect', win);
    end
    white = WhiteIndex(win);
    black = BlackIndex(win);
    minVal = 1; maxVal = 5;
    rating = (minVal + maxVal) / 2;
    anchors = {'Strongly disagree','Disagree','Neutral','Agree','Strongly agree'};

    persistent keyLeft keyRight keyEnter
    if isempty(keyLeft)
        KbName('UnifyKeyNames');
        keyLeft  = KbName('LeftArrow');
        keyRight = KbName('RightArrow');
        keyEnter = getEnterKeysLocal();
    end

    % Layout matches the old project's questionnaire slider
    bw      = winRect(3) * 0.7;
    x0      = winRect(3) * 0.15;
    yPrompt = winRect(4) * 0.30; % keep questionnaire text near top
    yBarTop = winRect(4) * 0.60;
    yNum    = yBarTop - 0.05 * winRect(4);
    barH    = 0.02 * winRect(4);

    qtxt = sprintf('Q%d/%d: %s', idx, total, question);
    ShowCursor;

    while true
        Screen('FillRect', win, white);

        % Question text (wrapped to width)
        [qWrapped, useSize] = wrapTextToWidth(win, qtxt, 0.80 * winRect(3), 24);
        oldQ = Screen('TextSize', win);
        Screen('TextSize', win, useSize);
        DrawFormattedText(win, qWrapped, 'center', yPrompt, black, 999, [], [], 1.4);
        Screen('TextSize', win, oldQ);

        % Bar
        Screen('FillRect', win, black, [x0 yBarTop x0 + bw yBarTop + barH]);

        % Tick marks + anchors
        oldSz = Screen('TextSize', win);
        Screen('TextSize', win, 20);
        for v = minVal:maxVal
            xi = x0 + ((v - minVal) / (maxVal - minVal)) * bw;
            Screen('DrawLine', win, white, xi, yBarTop, xi, yBarTop + barH, 3);
            lab = anchors{v};
            DrawFormattedText(win, lab, 'center', yBarTop + 0.06 * winRect(4), black, 999, [], [], 1.2, [], ...
                [xi-90, yBarTop + 0.06 * winRect(4), xi+90, yBarTop + 0.12 * winRect(4)]);
        end
        Screen('TextSize', win, oldSz);

        % Knob
        xVal = x0 + ((rating - minVal) / (maxVal - minVal)) * bw;
        yC   = yBarTop + barH/2;
        knobR = max(8, round(0.018 * winRect(4)));
        Screen('FillOval', win, [0 0 255], [xVal-knobR, yC-knobR, xVal+knobR, yC+knobR]);

        % Numeric value
        DrawFormattedText(win, sprintf('%d', round(rating)), 'center', yNum, black);

        Screen('Flip', win);

        [down, ~, keyCode] = KbCheck;
        checkForEscape(keyCode);

        if down
            if any(keyCode(keyLeft))
                rating = max(minVal, rating-1);
                KbReleaseWait;
            elseif any(keyCode(keyRight))
                rating = min(maxVal, rating+1);
                KbReleaseWait;
            elseif any(keyCode(keyEnter))
                KbReleaseWait;
                break;
            end
        end

        % Mouse selection on bar
        [mx, my, buttons] = GetMouse(win);
        inBar = (mx >= x0 && mx <= x0 + bw && my >= yBarTop - 0.04 * winRect(4) && my <= yBarTop + barH + 0.04 * winRect(4));
        if any(buttons) && inBar
            pos = min(1, max(0, (mx - x0) / bw));
            rating = round(minVal + pos * (maxVal - minVal));
        end

        WaitSecs(0.004);
    end
end

function [txtWrapped, useSize] = wrapTextToWidth(win, txt, maxWidthPx, sizeCandidates)
    if nargin < 4 || isempty(sizeCandidates)
        sizeCandidates = [28 24 20];
    end
    if isstring(txt), txt = char(txt); end
    if ~ischar(txt),  txt = char(string(txt)); end

    txtWrapped = txt;
    useSize = sizeCandidates(1);
    for s = sizeCandidates
        Screen('TextSize', win, s);
        b = Screen('TextBounds', win, txt);
        if (b(3) - b(1)) <= maxWidthPx
            useSize = s;
            return;
        end
    end

    % If still too wide, hard-wrap by words
    words = regexp(txt, '\s+', 'split');
    lines = {};
    cur = '';
    Screen('TextSize', win, sizeCandidates(end));
    for i = 1:numel(words)
        trial = strtrim(strjoin({cur, words{i}}, ' '));
        bounds = Screen('TextBounds', win, trial);
        if ~isempty(cur) && (bounds(3)-bounds(1) > maxWidthPx)
            lines{end+1} = cur; %#ok<AGROW>
            cur = words{i};
        else
            cur = trial;
        end
    end
    if ~isempty(cur)
        lines{end+1} = cur; %#ok<AGROW>
    end
    txtWrapped = strjoin(lines, sprintf('\n'));
    useSize = sizeCandidates(end);
end

function idx = getEnterKeysLocal()
    idx = [];
    try KbName('UnifyKeyNames'); catch, end
    for nm = {'Return','Enter'}
        try
            k = KbName(nm{1});
            idx = unique([idx(:); k(:)]);
        catch
        end
    end
    idx = idx(isfinite(idx));
end

function waitForEnterLocal()
    keys = getEnterKeysLocal();
    KbReleaseWait;
    while true
        [down, ~, kc] = KbCheck;
        checkForEscape(kc);
        if down && any(kc(keys))
            KbReleaseWait;
            break;
        end
        WaitSecs(0.01);
    end
end

function skipped = waitForEnterOrSkipLocal(win, skipRect)
    skipped = false;
    keys = getEnterKeysLocal();
    keySkip = KbName('s');
    KbReleaseWait;
    while true
        [down, ~, kc] = KbCheck;
        checkForEscape(kc);
        if down
            if any(kc(keys))
                KbReleaseWait;
                break;
            elseif kc(keySkip)
                KbReleaseWait;
                skipped = true;
                break;
            end
        end

        [mx, my, buttons] = GetMouse(win);
        if any(buttons)
            if mx >= skipRect(1) && mx <= skipRect(3) && my >= skipRect(2) && my <= skipRect(4)
                skipped = true;
                while any(buttons)
                    [~, ~, buttons] = GetMouse(win);
                    WaitSecs(0.01);
                end
                break;
            end
        end
        WaitSecs(0.01);
    end
end

function drawSkipButtonLocal(win, skipRect, textColor)
    btnFill = [230 230 230];
    Screen('FillRect', win, btnFill, skipRect);
    Screen('FrameRect', win, textColor, skipRect, 2);
    oldSz = Screen('TextSize', win);
    Screen('TextSize', win, 18);
    DrawFormattedText(win, 'Skip to Phase 1', 'center', 'center', textColor, [], [], [], [], [], skipRect);
    Screen('TextSize', win, oldSz);
end
