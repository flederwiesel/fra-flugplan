<h3><?= $STRINGS['specials-header'] ?></h3>
<div id="specials">
	<div>
		<div><?= $STRINGS['specials-1'] ?></div>
	</div>
<?php

include 'photodb.php';

require_once("watchlist.php");

if ($db)
{
	try
	{
		$watchlist = new Watchlist($db, __UID_SHARED__);
		$watchlist->renderList($photodb, $PhotodbSearchUrl);
	}
	catch (PDOException $ex)
	{
		$error = PDOErrorInfo($ex, $STRINGS['dberror']);
	}
}

?>
</div>
<a href="#top"><div id="backToTop"></div></a>
