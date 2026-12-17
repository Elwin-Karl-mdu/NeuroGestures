function lv = LogVar(x)
% Beräknar log-varians per kanal (1x2)
    epsVal = 1e-12;
    lv = log(var(x, 0, 1) + epsVal);
end