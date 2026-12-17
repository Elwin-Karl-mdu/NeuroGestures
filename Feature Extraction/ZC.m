
function feature = ZC(x, threshold)

% ZC - Zero Crossing feature with adaptive threshold.
%
% x         : EMG window (samples x channels)
% threshold : One threshold per channel, or scalar
%
% Counts zero crossings only when the signal change
% is sufficiently large.

    x1 = x(1:end-1,:);
    x2 = x(2:end,:);

    crossings = (x1 .* x2 < 0);

    valid = abs(x2 - x1) >= threshold;

    feature = sum(crossings & valid, 1);

end
