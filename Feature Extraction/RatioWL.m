function r = RatioWL(x)
% Beräknar hur stor andel av total Waveform Length som ligger i kanal 1
    wl = WL(x);
    epsVal = 1e-12;
    r = wl(1) / (wl(1) + wl(2) + epsVal);
end