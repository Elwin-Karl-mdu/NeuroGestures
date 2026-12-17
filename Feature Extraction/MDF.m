function mdf = MDF(x, fs)
% Beräknar medianfrekvens (Median Frequency) per kanal (1x2)
    if nargin < 2 || isempty(fs)
        fs = 1000;
    end

    epsVal = 1e-12;
    N = size(x, 1);
    nfft = 2^nextpow2(N);
    P = abs(fft(x, nfft, 1)).^2;
    halfIdx = 1:(nfft/2 + 1);
    P_half = P(halfIdx, :);
    freqs = (0:(nfft/2))' * (fs / nfft);

    cumPower = cumsum(P_half, 1);
    totalPower = cumPower(end, :) + epsVal;

    mdf = zeros(1, size(x, 2));
    for ch = 1:size(x, 2)
        idx = find(cumPower(:, ch) >= 0.5 * totalPower(ch), 1, 'first');
        if isempty(idx)
            mdf(ch) = 0;
        else
            mdf(ch) = freqs(idx);
        end
    end
end