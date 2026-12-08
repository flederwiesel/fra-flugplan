<?php

class ErrorResponse extends RuntimeException
{
	private string $ref = "";
	private static $messages = [
		'400' => 'Bad request',
		'405' => 'Method Not Allowed',
		'500' => 'Internal Server Error'
	];

	public function __construct(?string $message = null, int $code = 500)
	{
		parent::__construct();

		$this->ref = uniqid();
		$this->code = key_exists($code, self::$messages) ? $code : 500;
		$this->message = $message === null ? self::$messages[$code]: $message;

		$trace = str_replace("\n", "\n    ", $this->getTraceAsString());

		syslog(LOG_ERR, "[{$this->ref}] {$this->code} {$this->message}\n    {$trace}");
	}

	public function getRef()
	{
		return $this->ref;
	}
}

?>
