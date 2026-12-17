
function [filteredEMG, state] = filterEMG(emg, fs, state, mode)
% FILTEREMG Butterworth bandpass filtering for EMG signals.
%
% Inputs:
%   emg   - EMG data (samples x channels)
%   fs    - Sampling frequency (Hz)
%   state - Filter state (use [] to initialize)
%   mode  - "offline" or "realtime"
%
% Outputs:
%   filteredEMG - Filtered EMG data
%   state       - Updated filter state

% Default mode
if nargin < 4 || isempty(mode)
    mode = "offline";
end

% Validate input
validateattributes(emg, {'numeric'}, ...
    {'2d', 'nonempty', 'real', 'finite'});

validateattributes(fs, {'numeric'}, ...
    {'scalar', 'positive', 'finite'});

if fs <= 900
    error('Sampling frequency must exceed 900 Hz.');
end

% Filter specifications
lowCutoff = 20;
highCutoff = 450;
filterOrder = 4;

% Design Butterworth filter
[b, a] = butter(filterOrder, ...
    [lowCutoff highCutoff] / (fs/2), 'bandpass');

numChannels = size(emg, 2);

% Offline filtering
if strcmpi(mode, 'offline')

    filteredEMG = filtfilt(b, a, double(emg));
    state = [];

    % Real-time filtering
elseif strcmpi(mode, 'realtime')

    if isempty(state)

    state.fs = fs;
    state.b = b;
    state.a = a;

    filterOrderActual = max(length(a), length(b))-1;

    state.zi = zeros(filterOrderActual, numChannels);

    % Initialize each channel using its first input sample
    for ch = 1:numChannels

        initialInput = double(emg(1,ch));

        state.zi(:,ch) = filtic(b, a, ...
            zeros(filterOrderActual,1), ...
            initialInput * ones(filterOrderActual,1));

    end

else

        if state.fs ~= fs || ...
                ~isequal(state.b, b) || ...
                ~isequal(state.a, a) || ...
                size(state.zi,2) ~= numChannels

            error('Filter state does not match input. Reset state.');

        end

    end

    filteredEMG = zeros(size(emg));

    for ch = 1:numChannels

        [filteredEMG(:,ch), state.zi(:,ch)] = ...
            filter(b, a, double(emg(:,ch)), state.zi(:,ch));

    end

else

    error('Mode must be "offline" or "realtime".');

end

end
