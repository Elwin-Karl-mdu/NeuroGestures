function r = RatioMAV(x)
% Beräknar hur stor andel av total MAV som ligger i kanal 1
    mav = MAV(x);
    epsVal = 1e-12;
    r = mav(1) / (mav(1) + mav(2) + epsVal);
end