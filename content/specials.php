<h3><?= $STRINGS['specials-header'] ?></h3>
<div id="specials">
	<div>
		<div><?= $STRINGS['specials-1'] ?></div>
		<div><?= $STRINGS['specials-2'] ?></div>
		<div class="b"><?= $STRINGS['specials-3'] ?></div>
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
	<dialog id="dialog">
		<h4>
			<span class="add"><?= $STRINGS['specials-add'] ?></span>
			<span class="del"><?= $STRINGS['specials-del'] ?></span>
			<span class="upd"><?= $STRINGS['specials-upd'] ?></span>
		</h4>
		<div>
			<div class="status error"></div>
			<div>
				<label for="reg"><?= $STRINGS['reg'] ?></label>
				<input type="text" name="reg" placeholder="<?= $STRINGS['reg-placeholder'] ?>" autofocus></input>
			</div>
			<div>
				<label for="comment"><?= $STRINGS['comment'] ?></label>
				<input type="text" name="comment" placeholder="<?= htmlspecialchars($STRINGS['comment-placeholder']) ?>"></input>
			</div>
			<div>
				<label for="evidence"><?= $STRINGS['evidence'] ?></label>
				<textarea name="evidence" placeholder="<?= htmlspecialchars($STRINGS['evidence-placeholder']) ?>"></textarea>
			</div>
		</div>
		<div class="button-anchor">
			<div>
				<button name="cancel" commandfor="dialog" command="close"><?= $STRINGS['cancel'] ?></button>
				<button name="submit"><?= $STRINGS['submit'] ?></button>
			</div>
		</div>
		<div id="inflight" class="hidden"></div>
	</dialog>
	<div id="snackbar" class="success">
		<div><?= $STRINGS['awaiting-approval'] ?></div>
		<div class="close"></div>
	</div>
</div>
<a href="#top"><div id="backToTop"></div></a>
<script type="text/javascript" src="<?= Asset::src('script/specials.js') ?>" async></script>
