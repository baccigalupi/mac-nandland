module leds_on (
	output LED1,
	output LED2,
	output LED3,
	output LED4
);

	assign {LED1, LED2, LED3, LED4} = 4'b1111;
endmodule
