function [winnerIdx, liking, indecision, rtChoice, rtLiking, rtIndecision] = runOneTrial(category, imgPaths, iIdx, jIdx, win, winRect)
% runOneTrial  Display two items, collect choice + ratings with embedded slider + RTs.

    rect = winRect;
    if isempty(rect)
        rect = Screen('Rect', win);
    end
    [cx, cy] = RectCenter(rect);

    white = WhiteIndex(win);

    % Randomize left/right assignment to avoid side bias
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

    thumbSize = min(320, winRect(4) * 0.35);
    leftRect  = CenterRectOnPoint([0 0 thumbSize thumbSize], cx - 260, cy);
    rightRect = CenterRectOnPoint([0 0 thumbSize thumbSize], cx + 260, cy);
    promptY   = cy - thumbSize - 80;

    while true
        drawPairScene();
        Screen('Flip', win);

        winnerIdx = [];
        rtChoice = NaN;
        choiceStart = GetSecs;
        while isempty(winnerIdx)
            [~, ~, keyCode] = KbCheck;
            checkForEscape(keyCode);

            if keyCode(KbName('LeftArrow'))
                winnerIdx = leftIdx;
                rtChoice = GetSecs - choiceStart;
            elseif keyCode(KbName('RightArrow'))
                winnerIdx = rightIdx;
                rtChoice = GetSecs - choiceStart;
            end
        end

        if winnerIdx == leftIdx
            selectedTex = texLeft;
        else
            selectedTex = texRight;
        end

        selectedRect = CenterRectOnPoint([0 0 thumbSize thumbSize], cx, cy - thumbSize - 30);

        layoutIndecision = @() drawPostChoiceScene(selectedTex);
        layoutLiking = @() drawChosenOnly(selectedTex);

        [indecision, rtIndecision, goBack] = getSliderInput(win, ...
            'How difficult was it to choose between these two options? (1-100)', layoutIndecision, [], true);
        if goBack
            continue;
        end

        [liking, rtLiking, goBack] = getSliderInput(win, ...
            'How much do you like the chosen item? (1-100)', layoutLiking, [], true);
        if goBack
            continue;
        end

        break;
    end

    Screen('Close', texLeft);
    Screen('Close', texRight);

    showFixation(win, winRect, 0.5);

    function drawPairScene()
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, texLeft,  [], leftRect);
        Screen('DrawTexture', win, texRight, [], rightRect);
        DrawFormattedText(win, ...
            'Which one do you prefer?', ...
            'center', promptY, [0 0 0], [], [], [], 1.4);
    end

    function drawPostChoiceScene(selectedTexLocal)
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, selectedTexLocal, [], selectedRect);
        Screen('DrawTexture', win, texLeft,  [], leftRect);
        Screen('DrawTexture', win, texRight, [], rightRect);
    end

    function drawChosenOnly(selectedTexLocal)
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, selectedTexLocal, [], selectedRect);
    end

end
