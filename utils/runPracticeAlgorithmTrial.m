function [liking, indecision, matchAgreement] = runPracticeAlgorithmTrial(imgPaths, iIdx, jIdx, algoChoice, win, winRect, rtDelay)
% runPracticeAlgorithmTrial  Practice algorithm trial with arrows and thinking cue.

    if nargin < 7 || isempty(rtDelay)
        rtDelay = 0;
    end

    rect = winRect;
    if isempty(rect)
        rect = Screen('Rect', win);
    end
    [cx, cy] = RectCenter(rect);

    white = WhiteIndex(win);

    if rand < 0.5
        leftIdx = iIdx;
        rightIdx = jIdx;
    else
        leftIdx = jIdx;
        rightIdx = iIdx;
    end

    imgLeft  = imread(imgPaths{leftIdx});
    imgRight = imread(imgPaths{rightIdx});

    texLeft  = Screen('MakeTexture', win, imgLeft);
    texRight = Screen('MakeTexture', win, imgRight);

    thumbSize = min(320, rect(4) * 0.35);
    leftRect  = CenterRectOnPoint([0 0 thumbSize thumbSize], cx - 260, cy);
    rightRect = CenterRectOnPoint([0 0 thumbSize thumbSize], cx + 260, cy);

    if algoChoice == leftIdx
        rectChoice = leftRect;
        choiceTex = texLeft;
    else
        rectChoice = rightRect;
        choiceTex = texRight;
    end

    selectedRect = CenterRectOnPoint([0 0 thumbSize thumbSize], cx, cy - thumbSize - 30);

    % Show pair without highlight, then animate thinking cue before revealing AI choice
    drawNeutralScene();
    Screen('Flip', win);
    thinkDur = rtDelay;
    if thinkDur <= 0
        thinkDur = 0.6;
    end
    tStart = GetSecs;
    while (GetSecs - tStart) < thinkDur
        drawNeutralScene();
        dots = repmat('.', 1, mod(floor((GetSecs - tStart) / 0.2), 3) + 1);
        DrawFormattedText(win, ['ALGORITHM THINKING' dots], 'center', winRect(4) * 0.18, [0 0 0]);
        Screen('Flip', win);
        WaitSecs(0.02);
    end

    drawAlgorithmScene();
    Screen('Flip', win);

    % Collect difficulty after the recommendation is shown (no arrows during question)
    layoutIndecision = @() drawAlgorithmSceneNoArrows();
    [indecision, ~] = getSliderInput(win, ...
        'How difficult was it to choose between these two options?', layoutIndecision);

    layoutLiking = @() drawChosenOnly();
    [liking, ~] = getSliderInput(win, 'How much do you like the chosen item? (1-100)', layoutLiking);

    % Remove images, then ask agreement
    Screen('FillRect', win, white);
    Screen('Flip', win);
    [matchAgreement, ~] = getAgreementSlider(win, @() Screen('FillRect', win, white));

    Screen('Close', texLeft);
    Screen('Close', texRight);

    showFixation(win, winRect, 0.4);

    function drawChosenOnly()
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, choiceTex, [], selectedRect);
    end

    function drawAlgorithmScene()
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, choiceTex, [], selectedRect);

        Screen('DrawTexture', win, texLeft,  [], leftRect);
        Screen('DrawTexture', win, texRight, [], rightRect);
        Screen('FrameRect', win, [255 50 50], rectChoice, 6);
        drawPracticeArrows(win, leftRect, rightRect, winRect);
    end

    function drawAlgorithmSceneNoArrows()
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, choiceTex, [], selectedRect);

        Screen('DrawTexture', win, texLeft,  [], leftRect);
        Screen('DrawTexture', win, texRight, [], rightRect);
        Screen('FrameRect', win, [255 50 50], rectChoice, 6);
    end

    function drawNeutralScene()
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, texLeft,  [], leftRect);
        Screen('DrawTexture', win, texRight, [], rightRect);
        drawPracticeArrows(win, leftRect, rightRect, winRect);
    end

    function [resp, rt] = getAgreementSlider(winLocal, layoutLocal)
        % 3-point slider: No (left) / Neutral (middle) / Yes (right)
        rectLocal = Screen('Rect', winLocal);
        bw = rectLocal(3) * 0.7;
        x0 = rectLocal(3) * 0.15;
        yPrompt = rectLocal(4) * 0.14;
        yBarTop = rectLocal(4) * 0.70;
        yNum = yBarTop - 0.05 * rectLocal(4);
        yAnchors = rectLocal(4) * 0.78;
        barH = 0.02 * rectLocal(4);

        levels = [-1 0 1]; % -1: No, 0: Neutral, 1: Yes
        labels = {'No','Neutral','Yes'};
        idx = 2; % start at Neutral
        rt = NaN;
        ShowCursor;

        persistent keyLeft keyRight keyEnter
        if isempty(keyLeft)
            KbName('UnifyKeyNames');
            keyLeft  = KbName('LeftArrow');
            keyRight = KbName('RightArrow');
            keyEnter = getEnterKeysLocal();
        end

        t0 = GetSecs;
        while true
            layoutLocal();
            DrawFormattedText(winLocal, 'Did the algorithm''s choice match what you would choose?', 'center', yPrompt, [0 0 0]);

            Screen('FillRect', winLocal, [0 0 0], [x0 yBarTop x0+bw yBarTop+barH]);
            oldSz = Screen('TextSize', winLocal);
            Screen('TextSize', winLocal, 20);
            ticks = [0 0.5 1];
            for t = 1:3
                xi = x0 + ticks(t) * bw;
                Screen('DrawLine', winLocal, [255 255 255], xi, yBarTop, xi, yBarTop+barH, 3);
                DrawFormattedText(winLocal, labels{t}, 'center', yAnchors, [0 0 0], [], [], [], [], [], ...
                    [xi-90, yAnchors, xi+90, yAnchors+0.06*rectLocal(4)]);
            end
            Screen('TextSize', winLocal, oldSz);

            xiVal = x0 + ticks(idx) * bw;
            yC = yBarTop + barH/2;
            knobR = max(8, round(0.018 * rectLocal(4)));
            Screen('FillOval', winLocal, [0 0 255], [xiVal-knobR, yC-knobR, xiVal+knobR, yC+knobR]);
            DrawFormattedText(winLocal, labels{idx}, 'center', yNum, [0 0 0]);

            Screen('Flip', winLocal);

            [down, ~, kc] = KbCheck;
            checkForEscape(kc);
            if down
                if any(kc(keyLeft))
                    idx = max(1, idx-1);
                    KbReleaseWait;
                elseif any(kc(keyRight))
                    idx = min(3, idx+1);
                    KbReleaseWait;
                elseif any(kc(keyEnter))
                    rt = GetSecs - t0;
                    KbReleaseWait;
                    break;
                end
            end

            [mx, my, buttons] = GetMouse(winLocal);
            inBar = (mx >= x0 && mx <= x0+bw && my >= yBarTop-0.05*rectLocal(4) && my <= yBarTop+barH+0.05*rectLocal(4));
            if any(buttons) && inBar
                pos = (mx - x0) / bw;
                if pos < 0.25
                    idx = 1;
                elseif pos < 0.75
                    idx = 2;
                else
                    idx = 3;
                end
            end

            WaitSecs(0.004);
        end

        resp = levels(idx);
    end

    function idx = getEnterKeysLocal()
        % Safe Enter/Return lookup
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

end



