function pairs = runPracticePhase1(win, winRect)
% runPracticePhase1  Run 4 practice trials before Phase 1 using clothes images.

    imgPaths = loadClothesImages();
    pairs = getClothesPracticePairs(numel(imgPaths), 3);

    instr = ['PRACTICE TRIALS\n\n' ...
             'In each practice trial:\n' ...
             '1) Choose with LEFT/RIGHT.\n' ...
             '2) Rate how difficult the choice was (slider).\n' ...
             '3) Rate how much you like the chosen item (slider).\n\n' ...
             'Slider tips:\n' ...
             '- Use LEFT/RIGHT to move the knob.\n' ...
             '- Press ENTER to confirm.\n' ...
             '- Press SHIFT to go back to the decision step.\n\n' ...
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

    global practicePairsPhase1; practicePairsPhase1 = pairs;

    for p = 1:size(pairs, 1)
        runPracticeSelfTrial(imgPaths, pairs(p, 1), pairs(p, 2), win, winRect);
    end
end

