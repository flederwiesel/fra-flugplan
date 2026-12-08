const FILLED_OUT_REG = 1;
const FILLED_OUT_COMMENT = 2;
const FILLED_OUT_EVIDENCE = 4;
const FILLED_OUT_ALL = 7;

var filledOut = 0;
var currentRow = null;

class RequestError extends Error {
	constructor(ref, status, message) {
		super(message);

		this.name = this.constructor.name;
		this.status = status;
		this.ref = ref;
	}
}

function initDialog(dialog, action, reg = "", comment = "") {
	filledOut = 0;

	dialog.dataset.action = action;
	dialog.querySelector("button[name=submit]").classList.remove("inflight");

	// Hide status
	dialog.querySelector(".status").classList.remove("visible");

	// Show dialog controls that are relevant to the mode, hide others
	dialog.querySelectorAll("h4 span").forEach((element) => {
		if (element.classList.contains(action)) {
			element.classList.add("show");
		}
		else {
			element.classList.remove("show");
		}
	});

	with (dialog.querySelector("input[name=reg]")) {
		disabled = false;
		value = reg.trim();
		defaultValue = reg.trim();
		// Update `filledOut`
		dispatchEvent(new Event("input"));
	}

	with (dialog.querySelector("input[name=comment]")) {
		// Don't show comment field for removals
		if (action === "del") {
			parentNode.classList.add("hidden");

			filledOut |= FILLED_OUT_COMMENT;
		}
		else {
			parentNode.classList.remove("hidden");

			disabled = false;
			value = comment.trim();
			// Update `filledOut`
			dispatchEvent(new Event("input"));
		}
	}

	with (dialog.querySelector("textarea[name=evidence]")) {
		disabled = false;
		value = "";
	}

	// As evicence always need to be filled out, we can safely disable submit
	dialog.querySelector("button[name=submit]").disabled = true;
}

function onInputChange(element, submit) {
	if (element.value.length === 0) {
		switch (element.name) {
			case "reg":
				filledOut &= ~FILLED_OUT_REG;
				break;
			case "comment":
				filledOut &= ~FILLED_OUT_COMMENT;
				break;
			case "evidence":
				filledOut &= ~FILLED_OUT_EVIDENCE;
				break;
		}
	}
	else {
		switch (element.name) {
			case "reg":
				filledOut |= FILLED_OUT_REG;
				break;
			case "comment":
				filledOut |= FILLED_OUT_COMMENT;
				break;
			case "evidence":
				filledOut |= FILLED_OUT_EVIDENCE;
				break;
		}
	}

	submit.disabled = !(filledOut === FILLED_OUT_ALL);
}

function getRequestData(dialog) {
	var method;
	var data = {
		reg: dialog.querySelector("input[name=reg]").value,
		evidence: dialog.querySelector("textarea[name=evidence]").value,
	};

	if (dialog.dataset.action !== "del") {
		data.comment = dialog.querySelector("input[name=comment]").value;
	}

	if (dialog.dataset.action === "upd") {
		data.prev = dialog.querySelector("input[name=reg]").defaultValue;
	}

	switch (dialog.dataset.action)
	{
	case "del":
		method = "DELETE";
		break;
	case "upd":
		method = "PATCH";
		break;
	default:
		method = "POST";
		break;
	}

	return {
		method: method,
		data: data,
	}
}

const dialog = document.querySelector("dialog");

document.querySelectorAll("#specials table button").forEach(
	function(element) {
		element.addEventListener("click", (event) => {
			var reg = "";
			var comment = "";
			var values;

			if (event.target.dataset.action === "add") {
				currentRow = null;
			}
			else {
				// Pre-populate reg/comment from table row for add/update
				currentRow = event.target.parentNode.parentNode;
				values = currentRow.querySelectorAll("td").values();
				reg = values.next().value.innerText;
				comment = values.next().value.innerText;
			}

			initDialog(dialog, event.target.dataset.action, reg, comment);
			dialog.showModal();
		}
	);
});

const submit = document.querySelector("dialog button[name=submit]");

// Enable/disable submit according to inputs being filled out
document.querySelectorAll("dialog input, dialog textarea").forEach((element) => {
	element.addEventListener("input", (event) => {
		onInputChange(event.target, submit);
	});
});

// Add dialog button event listeners
document.querySelector("dialog button[name=cancel]").
addEventListener("click", async function(event) {
	dialog.close(event.target.name);
})

submit.addEventListener("click", async function(event) {
	event.target.disabled = true;

	dialog.querySelectorAll("input, textarea").forEach((element) => {
		element.disabled = true;
	});

	const url = "/api/watchlist/shared";

	try {
		dialog.querySelector("#inflight").classList.remove("hidden");

		const request = getRequestData(dialog);
		const response = await fetch(url, {
			method: request.method,
			body: JSON.stringify(request.data),
		});

		if (response.ok) {
			if (response.status !== 204) {
				const result = await response.json();
			}
		}
		else {
			const result = await response.json();
			throw new RequestError(result.ref, response.status, response.statusText);
		}

		dialog.close(event.target.name);

		// Update rows to reflect request - even if lost after reload...
		if (currentRow !== null) {
			currentRow.classList.add(dialog.dataset.action);

			if (dialog.dataset.action === "upd") {
				currentRow.classList.remove("del");

				with (currentRow.querySelectorAll("td")) {
					item(0).innerHTML = request.data.reg;
					item(1).innerHTML = request.data.comment;
				}
			}
		}

		// Show snackbar, so the user knows the request has been sent sucessfully
		with (document.querySelector("#snackbar")) {
			classList.add("visible");

			setTimeout(function() {
				classList.remove("visible");
			}, 5000);
		}
	}
	catch (error) {
		with (dialog.querySelector(".status")) {
			classList.add("visible");

			if (error.name === "RequestError") {
				innerHTML =
					`An error occured: ${error.status} ${error.message}.` +
					` Ticket number: ${error.ref}`;
			}
			else {
				innerHTML = "An unexpected error occured.";
			}
		}
	}
	finally {
		dialog.querySelectorAll("input, textarea").forEach((element) => {
			element.disabled = false;
		});

		event.target.disabled = false;
		dialog.querySelector("#inflight").classList.add("hidden");
	}
});

const snackclose = document.querySelector("#snackbar .close");

snackclose.addEventListener("click", (event) => {
	event.target.parentNode.classList.remove("visible");
});
