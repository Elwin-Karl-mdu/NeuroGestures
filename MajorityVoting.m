function [gesture, history] = MajorityVoting(newGesture, history, voteWindow)

    % Input validation
    validGestures = ["0", "1", "2", "5", "6"];

    validateattributes(newGesture, {'string'}, {'scalar'});
    validateattributes(history, {'string'}, {'2d'});
    validateattributes(voteWindow, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'integer', 'positive'});

    if ~ismember(newGesture, validGestures)
        error('Invalid gesture.');
    end

    if ~all(ismember(history(:), validGestures))
        error('History contains invalid gestures.');
    end

    % Add the latest prediction
    history(end + 1) = newGesture;

    % Keep only the latest predictions
    if numel(history) > voteWindow
        history = history(end - voteWindow + 1:end);
    end

    % Find the most common gesture
    gesture = string(mode(str2double(history)));

end