function checkForEscape(keyCode)
% checkForEscape  Abort the experiment if ESCAPE was pressed.

    persistent escKey
    if isempty(escKey)
        escKey = KbName('ESCAPE');
    end

    if keyCode(escKey)
        Screen('CloseAll');
        error('Experiment aborted by pressing ESC.');
    end
end
