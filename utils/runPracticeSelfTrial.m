function [choice, liking, indecision] = runPracticeSelfTrial(imgPaths, iIdx, jIdx, win, winRect)
% runPracticeSelfTrial  Practice self-choice trial with arrows.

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
    promptY   = cy - 280;
    selectedRect = CenterRectOnPoint([0 0 thumbSize thumbSize], cx, cy - thumbSize - 30);

    choice = [];
    liking = NaN;
    indecision = NaN;

    while true
        drawPairSceneChoice();
        Screen('Flip', win);

        choice = [];
        KbReleaseWait;
        while isempty(choice)
            [~, ~, keyCode] = KbCheck;
            checkForEscape(keyCode);

            if keyCode(KbName('LeftArrow'))
                choice = leftIdx;
            elseif keyCode(KbName('RightArrow'))
                choice = rightIdx;
            end
        end

        if choice == leftIdx
            selectedTex = texLeft;
        else
            selectedTex = texRight;
        end

        layoutIndecision = @() drawPairSceneWithChosen(selectedTex);
        [indecision, ~, goBack] = getSliderInput(win, ...
            'How difficult was it to choose between these two options?', layoutIndecision, [], true);
        if goBack
            continue;
        end
        layoutLiking = @() drawChosenOnly(selectedTex);

        [liking, ~, goBack] = getSliderInput(win, ...
            'How much do you like the chosen item? (1-100)', layoutLiking, [], true);
        if goBack
            continue;
        end

        break;
    end

    Screen('Close', texLeft);
    Screen('Close', texRight);

    showFixation(win, winRect, 0.4);

    function drawPairSceneBase()
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, texLeft,  [], leftRect);
        Screen('DrawTexture', win, texRight, [], rightRect);
    end

    function drawPairSceneChoice()
        drawPairSceneBase();
        DrawFormattedText(win, 'Which one do you prefer?', 'center', promptY, [0 0 0], [], [], [], 1.4);
        drawPracticeArrows(win, leftRect, rightRect, winRect);
    end

    function drawPairSceneWithChosen(selectedTexLocal)
        drawPairSceneBase();
        Screen('DrawTexture', win, selectedTexLocal, [], selectedRect);
    end

    function drawChosenOnly(selectedTexLocal)
        Screen('FillRect', win, white);
        Screen('DrawTexture', win, selectedTexLocal, [], selectedRect);
    end
end




