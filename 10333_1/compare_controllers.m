warning('off', 'all');

T = 0.01;
a = 0.3;
ke = 1.2;
k1 = 1000;

stopTime = '10';  % Set the desired stop time in seconds
simOut = sim('model_simul', 'StopTime', stopTime);  % Run the simulation




t_f = simOut.tout;         % Time vector

y_f = simOut.simout.Data(:, 2); 


K_optimal = 34;  % Optimal K found from root locus
c = 0.2;          % Given c value
Ka = 1;           % Chosen Ka value

% Calculate PID parameters
Kp = K_optimal / (25 * Ka);
Ki = c * Kp;
 

num = K_optimal * [1 c];

den = conv(conv([1 0], [1 10]), [1 0.1]);

% Create open-loop transfer function
sys_open_loop = tf(num, den);
Time=10;
t = 0:T:Time;
% Create closed-loop system
sys_closed_loop = feedback(sys_open_loop, 1, -1);
step_magnitude = 50;

[y, t] = step(step_magnitude * sys_closed_loop, t);



% Plot the system response for the selected output
figure;
% Plot the first signal
plot(t_f, y_f, 'b');   % 'b' sets the line color to blue
hold on;                  % Keep the plot for adding more signals

% Plot the second signal (y) on the same figure
plot(t, y, 'r');          % 'r' sets the line color to red

% Add labels and title
xlabel('Time (seconds)');
ylabel('Response');
title('System Response: Comparison of Signals');

 


r = 50 * stepfun(t, 0);  % Create a step function that goes to 50 at t = 0
% Plot the second signal (y) on the same figure
plot(t, r, 'k--', 'LineWidth', 1.5);         
xlabel('Time (seconds)');
ylabel('Response');
title('System Response: Comparison of Signals');

% Add a legend to distinguish between the signals
legend('Signal 1 (yfuzzy)', 'Signal 2 (ylinear)','Input(r)');

hold on;

% Display the grid for better readability
grid on;

% Release the hold on the plot so other plots don't overwrite
hold off;

info = stepinfo(y_f, t_f);
riseTime = info.RiseTime;
overshoot = info.Overshoot;

% Display results
disp(['Rise Time of fuzzy-controller system : ', num2str(riseTime)]);
disp(['Overshoot of fuzzy-controller system: ', num2str(overshoot), '%']);

info = stepinfo(y, t);
riseTime = info.RiseTime;
overshoot = info.Overshoot;
% Display results
disp(['Rise Time of linear-controller system : ', num2str(riseTime)]);
disp(['Overshoot of linear-controller system: ', num2str(overshoot), '%']);