
function [features, state] = processEMGChunk( ...
    rawChunk, fs, state, kZC, kSSC, windowDuration, overlap)

% Process incoming two-channel EMG data.
% Returns one row of 24 features per completed window.

%% DEFAULT PARAMETERS

if nargin < 4 || isempty(kZC)
    kZC = 0.01;
end

if nargin < 5 || isempty(kSSC)
    kSSC = 0.01;
end

if nargin < 6 || isempty(windowDuration)
    windowDuration = 0.2;
end

if nargin < 7 || isempty(overlap)
    overlap = 0.5;
end


%% VALIDATE INPUTS

if size(rawChunk,2) ~= 2
    error('Expected exactly two EMG channels.');
end

if ~isnumeric(fs) || ~isscalar(fs) || ...
        ~isfinite(fs) || fs <= 0
    error('fs must be a positive finite scalar.');
end

if ~isscalar(windowDuration) || ...
        ~isfinite(windowDuration) || windowDuration <= 0
    error('windowDuration must be positive.');
end

if ~isscalar(overlap) || ...
        ~isfinite(overlap) || overlap < 0 || overlap >= 1
    error('Overlap must be between 0 and 1.');
end

if ~isscalar(kZC) || ~isfinite(kZC) || kZC < 0
    error('kZC must be non-negative.');
end

if ~isscalar(kSSC) || ~isfinite(kSSC) || kSSC < 0
    error('kSSC must be non-negative.');
end

features = zeros(0,24);

if isempty(rawChunk)
    return;
end


%% WINDOW SETTINGS

windowSize = round(windowDuration * fs);
stepSize = round(windowSize * (1-overlap));

if windowSize < 2 || stepSize < 1
    error('Invalid window or step size.');
end


%% INITIALIZE STATE

if nargin < 3 || isempty(state)

    state.filterState = [];
    state.buffer = zeros(0,2);

end


%% CAUSAL FILTERING

[filteredChunk, state.filterState] = ...
    filterEMG(rawChunk, fs, state.filterState, "realtime");


%% BUFFER FILTERED SAMPLES

state.buffer = [state.buffer; filteredChunk];


%% PROCESS COMPLETE WINDOWS

while size(state.buffer,1) >= windowSize

    currentWindow = state.buffer(1:windowSize,:);

    currentFeatures = ExtractFeatures( ...
        currentWindow, kZC, kSSC, fs);

    if numel(currentFeatures) ~= 24
        error('ExtractFeatures must return exactly 24 features.');
    end

    features(end+1,:) = currentFeatures(:)';

    % Remove processed samples while retaining overlap.
    state.buffer(1:stepSize,:) = [];

end

end
