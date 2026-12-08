<?php

require_once('../.config');
require_once('ErrorResponse.php');

try
{
	try
	{
		if (intval($_GET['uid'] ?? 0) !== -1)
			throw new ErrorResponse(400);

		$db = new PDO(
			sprintf(
				"mysql:host=%s;dbname=%s;charset=utf8",
				DB_HOSTNAME,
				DB_NAME
			),
			DB_USERNAME,
			DB_PASSWORD,
			[
				PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
				PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
				PDO::MYSQL_ATTR_INIT_COMMAND => "SET NAMES 'utf8mb4'",
			]
		);

		$st = $db->query(
			'SELECT `reg`, `comment` FROM `watchlist` where `user` = -1;'
		);

		echo json_encode($st->fetchAll(PDO::FETCH_KEY_PAIR));
	}
	catch (PDOException $e)
	{
		throw new ErrorResponse("Database error.", 500);
	}
	catch (Throwable $e)
	{
		if (is_a($e, 'ErrorResponse'))
			throw $e;
		else
			throw new ErrorResponse(get_class($e), 500);
	}
}
catch (ErrorResponse $e)
{
	http_response_code($e->getCode());
	echo json_encode((object)[
		"error" => $e->getCode(),
		"message" => $e->getMessage(),
		"ref" => $e->getRef(),
	]);
}

?>
