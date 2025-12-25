function [choice, liking, indecision, rtChoice, rtLiking, rtIndecision] = runSelfTrial(imgPaths, iIdx, jIdx, win, winRect)
% runSelfTrial  Show self-choice pair with embedded sliders and RTs.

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
    promptY   = cy - 280;

    while true
        drawPairScene();
        Screen('Flip', win);

        choice = [];
        rtChoice = NaN;
        choiceStart = GetSecs;
        while isempty(choice)
            [~, ~, keyCode] = KbCheck;
            checkForEscape(keyCode);

            if keyCode(KbName('LeftArrow'))
                choice = leftIdx;
                rtChoice = GetSecs - choiceStart;
            elseif keyCode(KbName('RightArrow'))
                choice = rightIdx;
                rtChoice = GetSecs - choiceStart;
            end
        end

        if choice == leftIdx
            selectedTex = texLeft;
        else
            selectedTex = texRight;
        end
        selectedRect = CenterRectOnPoint([0 0 thumbSize thumbSize], cx, cy - thumbSize - 30);
        layoutIndecision = @() drawHighlightScene(selectedTex);
        layoutLiking = @() drawChosenOnly(selectedTex);

        [indecision, rtIndecision, goBack] = getSliderInput(win,'How difficult was it to choose between these two options?', layoutIndecision, [], true);
        if goBack
            continue;
        end
        [liking, rtLiking, goBack] = getSliderInput(win,'How much do you like the chosen item? (1-100)', layoutLiking, [], true);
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

    function drawHighlightScene(selectedTexLocal)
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
