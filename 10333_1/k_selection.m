c = 0.2; 
K = 1;

% Define the numerator and denominator of the transfer function
num = K * [1 c];



% Define the coefficients of each factor for the denominator
factor1 = [1 0];     % s

factor2 = [1 10];    % s + 10
factor3 = [1 0.1];   % s + 0.1

% Convolve the factors to get the overall denominator
den = conv(conv(factor1, factor2), factor3);


sys_open_loop=tf(num, den);

% Plot the root locus

figure;
rlocus(sys_open_loop);
title('Root Locus of the Given System');

K_opt=34;
sys_open_loop = K_opt*tf(num, den);

sys_closed_loop = feedback(sys_open_loop, 1, -1);

info = stepinfo(sys_closed_loop);
overshoot = info.Overshoot;
rise_time = info.RiseTime;

disp(['Best K: ', num2str(K_opt)]);
disp(['Overshoot: ', num2str(overshoot)]);
disp(['Rise Time: ', num2str(rise_time)]);



% Plot the step response
figure;
step(sys_closed_loop);
title(['Step response of the closed loop system with K = ', num2str(K_opt)]);
grid on;

Ka=1;
Kp = K_opt / (25 * Ka);
Ki = c * Kp;

if overshoot < 8 && rise_time < 0.6
    disp('Specifications met');
else
    disp('Specifications not met');
end
% Display PID parameters
disp(['Kp: ', num2str(Kp)]);
disp(['Ki: ', num2str(Ki)]);