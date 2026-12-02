
`timescale 1ns/1ps

module fft_testbench;

    parameter N = 1024;
    parameter PI = 3.141592653589793;
    parameter FS = 16000;
    parameter FREQ = 2000;
    parameter AMPLITUDE = 12000;

    // FFT input signals
    reg clk;
    reg resetn;
    reg start;

    reg signed [15:0] audio_sample;
    reg sample_valid;

    wire sample_ready;

    // FFT output signals
    reg [9:0] result_addr;

    wire signed [26:0] result_real;
    wire signed [26:0] result_imag;

    wire done;

    // Testbench variables
    integer i;
    integer errors;

    integer expected_real;
    integer expected_imag;

    real angle;

    // =====================================
    // Instantiate FFT processor
    // =====================================

    fft_top DUT (
        .clk(clk),
        .resetn(resetn),
        .start(start),

        .audio_sample(audio_sample),
        .sample_valid(sample_valid),
        .sample_ready(sample_ready),

        .result_addr(result_addr),

        .result_real(result_real),
        .result_imag(result_imag),

        .done(done)
    );

    // =====================================
    // Generate 50 MHz clock
    // =====================================

    initial clk = 0;

    always #10 clk = ~clk;

    // =====================================
    // Absolute value function
    // =====================================

    function integer abs_value;
        input integer value;

        begin
            if (value < 0)
                abs_value = -value;
            else
                abs_value = value;
        end
    endfunction

    // =====================================
    // Start a new FFT frame
    // =====================================

    task start_fft;

        begin
            @(negedge clk);
            start = 1;

            @(negedge clk);
            start = 0;

            wait(sample_ready == 1);
        end

    endtask

    // =====================================
    // Send one audio sample
    // =====================================

    task send_sample;
        input signed [15:0] value;

        begin
            @(negedge clk);

            audio_sample = value;
            sample_valid = 1;

            @(posedge clk);

            while (sample_ready !== 1'b1)
                @(posedge clk);

            @(negedge clk);
            sample_valid = 0;
        end

    endtask

    // =====================================
    // Read one FFT frequency bin
    // =====================================

    task read_bin;
        input [9:0] address;

        begin
            @(negedge clk);

            result_addr = address;

            @(posedge clk);

            #1;
        end

    endtask

    // =====================================
    // Main simulation
    // =====================================

    initial begin

        resetn = 0;
        start = 0;

        audio_sample = 0;
        sample_valid = 0;

        result_addr = 0;
        errors = 0;

        // Reset FFT processor
        repeat (5) @(negedge clk);

        resetn = 1;


        // =================================
        // TEST 1: Impulse signal
        // =================================

        $display("Starting impulse test");

        start_fft;

        for (i = 0; i < N; i = i + 1) begin

            if (i == 0)
                send_sample(16'sd16384);
            else
                send_sample(16'sd0);

        end

        // Wait for FFT calculation
        wait(done == 1);

        $display("Impulse FFT completed");

        // Check all 1024 frequency bins
        for (i = 0; i < N; i = i + 1) begin

            read_bin(i);

            if ((result_real !== 27'sd16384) ||
                (result_imag !== 27'sd0)) begin

                errors = errors + 1;

                $display(
                    "ERROR bin %0d: real=%0d imag=%0d",
                    i, result_real, result_imag
                );

            end

        end

        $display("Impulse test errors: %0d", errors);


        // =================================
        // TEST 2: 2000 Hz sine wave
        // =================================

        $display("Starting sine wave test");

        start_fft;

        for (i = 0; i < N; i = i + 1) begin

            angle = 2.0 * PI * FREQ * i / FS;

            send_sample(
                $rtoi(AMPLITUDE * $sin(angle))
            );

        end

        wait(done == 1);

        $display("Sine wave FFT completed");

        // Check all frequency bins
        for (i = 0; i < N; i = i + 1) begin

            read_bin(i);

            expected_real = 0;
            expected_imag = 0;

            if (i == 128)
                expected_imag = -6144000;

            else if (i == 896)
                expected_imag = 6144000;

            // Allow fixed-point approximation
            if ((^result_real === 1'bx) ||
                (^result_imag === 1'bx) ||
                (abs_value(result_real -
                           expected_real) > 20000) ||
                (abs_value(result_imag -
                           expected_imag) > 20000)) begin

                errors = errors + 1;

                $display(
                    "ERROR bin %0d: real=%0d imag=%0d",
                    i, result_real, result_imag
                );

            end

            if ((i == 128) || (i == 896)) begin

                $display(
                    "Peak bin %0d: real=%0d imag=%0d",
                    i, result_real, result_imag
                );

            end

        end


        // =================================
        // Final test results
        // =================================

        if (errors == 0)
            $display("ALL FFT TESTS PASSED");
        else
            $display("TOTAL ERRORS: %0d", errors);

        $finish;

    end

    // Prevent simulation from running forever
    initial begin
        #2000000;

        $display("ERROR: Simulation timeout");

        $finish;
    end

endmodule
