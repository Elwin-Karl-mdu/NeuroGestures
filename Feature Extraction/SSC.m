
function feature = SSC(x, threshold)

% SSC - Slope Sign Changes with adaptive threshold.
%
% x         : EMG window (samples x channels)
% threshold : One threshold per channel, or scalar

    d = diff(x, 1, 1);

    d1 = d(1:end-1,:);
    d2 = d(2:end,:);

    slopeChanges = (d1 .* d2 < 0);

    valid = (abs(d1) >= threshold) | ...
            (abs(d2) >= threshold);

    feature = sum(slopeChanges & valid, 1);

end
