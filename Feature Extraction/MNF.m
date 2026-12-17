function mnf = MNF(x, fs)


    epsVal = 1e-12;
    N = size(x, 1);
    nfft = 2^nextpow2(N);
    P = abs(fft(x, nfft, 1)).^2;
    halfIdx = 1:(nfft/2 + 1);
    P_half = P(halfIdx, :);
    freqs = (0:(nfft/2))' * (fs / nfft);
    mnf = sum(freqs .* P_half, 1) ./ (sum(P_half, 1) + epsVal);
end