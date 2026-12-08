<?php

require_once('../.config');
require_once('ErrorResponse.php');


function getAction($method)
{
	switch ($method)
	{
	case 'POST':
		$action = 'Add';
		break;
	case 'PATCH':
		$action = 'Update';
		break;
	case 'DELETE':
		$action = 'Remove';
		break;
	default:
		throw new ErrorResponse(null, 405);
	}

	return $action;
}

function response(string $action, object $suggestion)
{
	if ($action === 'Remove')
		$message = "-{$suggestion->reg}";

	if ($action === 'Add')
		$message = "+{$suggestion->reg}";

	if ($action === 'Update')
	{
		if ($suggestion->prev === $suggestion->reg)
			$message = "~{$suggestion->prev}";
		else
			$message = "-{$suggestion->prev}\n+{$suggestion->reg}";
	}

	if ($suggestion->comment ?? null)
		$message .= " => '{$suggestion->comment}'";

	if ($suggestion->evidence ?? null)
		$message .= "\n{$suggestion->evidence}";

	return $message;
}

try
{
	try
	{
		$method = $_SERVER['REQUEST_METHOD'] ?? '<NONE>';
		$action = getAction($method);

		$json = file_get_contents("php://input");
		$suggestion = json_decode($json, false, 2, JSON_THROW_ON_ERROR);

		if (!($suggestion->reg ?? null))
			throw new ErrorResponse('`reg` invalid or missing.', 400);

		if ($method !== 'DELETE')
			if (!($suggestion->comment ?? null))
				throw new ErrorResponse('`comment` invalid or missing.', 400);

		if (!($suggestion->evidence ?? null))
			throw new ErrorResponse('`evidence` invalid or missing.', 400);

		if ($method === 'PATCH')
			if (!($suggestion->prev ?? null))
				throw new ErrorResponse('`prev` invalid or missing.', 400);

		$message = response($action, $suggestion);
		$to = ADMIN_EMAIL;
		$headers = [
			'From' => sprintf('FRA-Flugplan <%s>', ADMIN_EMAIL_FROM),
			'Content-type' => 'text/plain; charset=UTF-8',
		];

		mail($to, "{$action} special aircraft", $message, $headers);

		http_response_code(204);
	}
	catch (JsonException $e)
	{
		throw new ErrorResponse("Invalid JSON.", 400);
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
