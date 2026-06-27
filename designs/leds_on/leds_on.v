module leds_on (
	output LED2,
	output LED3,
	output LED4,
	output LED5
);

	assign {LED2, LED3, LED4, LED5} = 4'b1111;
endmodule
