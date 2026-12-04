clear;
clc;

fs = 2000;
N = 400;
t = (0:N-1)' / fs;

x1 = sin(2*pi*50*t + 0.1);
x2 = 2*sin(2*pi*50*t + 0.1);
x3 = sin(2*pi*100*t + 0.1);

figure;

subplot(3,1,1);
plot(t,x1);
title('Signal 1: 50 Hz, amplitude 1');

subplot(3,1,2);
plot(t,x2);
title('Signal 2: 50 Hz, amplitude 2');

subplot(3,1,3);
plot(t,x3);
title('Signal 3: 100 Hz, amplitude 1');
threshold = 0;

threshold = 0;

% Combine the three signals into a matrix
X = [x1, x2, x3];

% Calculate features
mav = MAV(X);
rmsValue = RMS(X);
wl = WL(X);
zc = ZC(X, threshold);
ssc = SSC(X, threshold);

% Signal names
Signal = ["Signal 1"; "Signal 2"; "Signal 3"];

% Create table
results = table(Signal, mav', rmsValue', wl', zc', ssc', ...
    'VariableNames', {'Signal', 'MAV', 'RMS', 'WL', 'ZC', 'SSC'});

disp(results);