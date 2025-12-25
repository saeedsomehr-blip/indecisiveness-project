function runPracticePhaseMixed(win, winRect, rtDelay)
% runPracticePhaseMixed  Run 4 practice trials before Phase Mixed using clothes images.

    if nargin < 3 || isempty(rtDelay)
        rtDelay = 0;
    end

    imgPaths = loadClothesImages();
    global practicePairsPhase1;
    if ~isempty(practicePairsPhase1) && size(practicePairsPhase1, 1) >= 2
        algoPairs = practicePairsPhase1(1:2, :);
    else
        algoPairs = [];
    end

    pairs = getClothesPracticePairs(numel(imgPaths), 4, algoPairs);

    instr = ['PRACTICE TRIALS (PHASE 2)\n\n' ...
             'In each practice trial:\n' ...
             '1) Self trials: YOU choose with LEFT/RIGHT.\n' ...
             '2) Rate how difficult the choice was (slider).\n' ...
             '3) Algorithm trials: the computer chooses for you.\n' ...
             '4) Rate how much you like the chosen item (slider).\n' ...
             '5) On algorithm trials, you will also answer an agreement question.\n\n' ...
             'Slider tips:\n' ...
             '- Use LEFT/RIGHT to move the knob.\n' ...
             '- Press ENTER to confirm.\n' ...
             '- Press SHIFT (self trials) to go back to the decision step.\n\n' ...
             'Press SPACE to start.'];
    DrawFormattedText(win, instr, 'center', 'center', [0 0 0], 70, [], [], 1.4);
    Screen('Flip', win);
    KbReleaseWait;
    while true
        [~, ~, kc] = KbCheck;
        if kc(KbName('space'))
            KbReleaseWait;
            break;
        end
        checkForEscape(kc);
        WaitSecs(0.01);
    end

    algoPairs = pairs(1:2, :);
    selfPairs = pairs(3:4, :);

    for p = 1:size(selfPairs, 1)
        runPracticeSelfTrial(imgPaths, selfPairs(p, 1), selfPairs(p, 2), win, winRect);
    end

    for p = 1:size(algoPairs, 1)
        iIdx = algoPairs(p, 1);
        jIdx = algoPairs(p, 2);
        if mod(iIdx + jIdx, 2) == 0
            algoChoice = iIdx;
        else
            algoChoice = jIdx;
        end
        runPracticeAlgorithmTrial(imgPaths, iIdx, jIdx, algoChoice, win, winRect, rtDelay);
    end

    outro = 'Practice complete. Press SPACE to continue.';
    DrawFormattedText(win, outro, 'center', 'center', [0 0 0], 70, [], [], 1.4);
    Screen('Flip', win);
    KbReleaseWait;
    while true
        [~, ~, kc] = KbCheck;
        if kc(KbName('space'))
            KbReleaseWait;
            break;
        end
        checkForEscape(kc);
        WaitSecs(0.01);
    end
end
